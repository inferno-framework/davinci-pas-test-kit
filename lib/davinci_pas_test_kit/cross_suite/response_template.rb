require_relative 'custom_extension_removal'

module DaVinciPASTestKit
  # Instantiates a tester-provided response template (parsed JSON) with values from a request - see the
  # "Response Instantiation" section of docs/Controlling-Simulated-Responses.md.
  class ResponseTemplate
    # Raised when the template's structure is invalid. Messages can be shown to the tester as-is.
    class TemplateError < StandardError; end

    INCLUSION_CRITERIA_URL =
      'https://inferno.healthit.gov/test-kits/davinci-pas/StructureDefinition/extension-inclusion-criteria'.freeze
    TOKEN_PATTERN = /\{\{([^}]+)\}\}/
    WHOLE_TOKEN_PATTERN = /\A\{\{([^}]+)\}\}\z/
    ITEM_VARIABLE_PATTERN = /%item\b/
    SELECTED_ITEM_KEYS = %w[item addItem].freeze
    CLAIM_ITEM_PATH = '%resource.entry.resource.ofType(Claim).item'.freeze

    # Whether the JSON contains anything to instantiate
    def self.template?(json)
      json.include?('{{') || json.include?(INCLUSION_CRITERIA_URL)
    end

    # @param extension [Hash] a parsed FHIR Extension.
    def self.inclusion_criteria?(extension)
      extension.is_a?(Hash) && extension['url'] == INCLUSION_CRITERIA_URL
    end

    # @param request [FHIR::Model] the resource expressions are evaluated against.
    # @param evaluator [#evaluate_fhirpath_results] see FhirpathUtils.
    def initialize(request, evaluator)
      @request = request
      @evaluator = evaluator
      @results = {}
    end

    # @param template [Hash] parsed JSON.
    # @return [Hash] the instantiated JSON.
    def instantiate(template)
      raise TemplateError, 'A response template must be a JSON object.' unless template.is_a?(Hash)

      instantiate_object(template)
    end

    private

    # @return [Array] the values that the template value becomes, in order.
    def expand(value)
      case value
      when Hash
        [instantiate_object(value)]
      when Array
        [value.flat_map { |item| expand(item) }]
      when String
        expand_string(value)
      else
        [value]
      end
    end

    def instantiate_object(object)
      if Array(object['extension']).any? { |extension| self.class.inclusion_criteria?(extension) }
        raise TemplateError,
              'The inclusion-criteria extension is only supported on ClaimResponse.item and ClaimResponse.addItem.'
      end

      claim_response = object['resourceType'] == 'ClaimResponse'
      object.each_with_object({}) do |(key, child), result|
        values = if claim_response && SELECTED_ITEM_KEYS.include?(key) && child.is_a?(Array)
                   [child.flat_map { |item| expand_item(item) }]
                 else
                   expand(child)
                 end
        values = [values] if values.size > 1
        result[key] = values.first unless values.empty? || values.first == []
      end
    end

    def expand_string(string)
      whole_token = string.match(WHOLE_TOKEN_PATTERN)
      return evaluate(whole_token[1]).filter_map { |result| copy_element(result) } if whole_token

      [string.gsub(TOKEN_PATTERN) { elements(evaluate(::Regexp.last_match(1))).grep_v(Enumerable).join(',') }]
    end

    # Copies an item with inclusion criteria for each request Claim.item that meets them, with %item referring
    # to that Claim.item. Items without criteria are kept once.
    def expand_item(item)
      criteria = inclusion_criteria_expression(item)
      return expand(item) if criteria.nil?

      template = without_inclusion_criteria(item)
      # Not parenthesized, since the FHIRPath service ignores an operator after `(...)[index].element`
      Array.new(claim_item_count) { |index| "#{CLAIM_ITEM_PATH}[#{index}]" }.filter_map do |claim_item|
        next unless truthy?(evaluate(criteria.gsub(ITEM_VARIABLE_PATTERN) { claim_item }))

        instantiate_object(with_item(template, claim_item))
      end
    end

    def inclusion_criteria_expression(item)
      return unless item.is_a?(Hash)

      extension = Array(item['extension']).find { |ext| self.class.inclusion_criteria?(ext) }
      return if extension.nil?

      expression = extension.dig('valueExpression', 'expression') if extension['valueExpression'].is_a?(Hash)
      return expression if expression.is_a?(String) && expression.present?

      raise TemplateError,
            'An inclusion-criteria extension must have a valueExpression with a FHIRPath expression, but found ' \
            "#{extension.except('url').to_json}."
    end

    def without_inclusion_criteria(item)
      extensions = item['extension'].reject { |extension| self.class.inclusion_criteria?(extension) }
      extensions.empty? ? item.except('extension') : item.merge('extension' => extensions)
    end

    # Replaces %item in the token expressions of an item copy
    def with_item(value, claim_item)
      case value
      when Hash
        value.transform_values { |child| with_item(child, claim_item) }
      when Array
        value.map { |child| with_item(child, claim_item) }
      when String
        value.gsub(TOKEN_PATTERN) { "{{#{::Regexp.last_match(1).gsub(ITEM_VARIABLE_PATTERN) { claim_item }}}}" }
      else
        value
      end
    end

    # Counted from the request itself, in the same order that FHIRPath indexes them
    def claim_item_count
      @claim_item_count ||= Array(@request.try(:entry)).sum do |entry|
        entry&.resource.is_a?(FHIR::Claim) ? Array(entry.resource.item).size : 0
      end
    end

    # The same rule as FhirpathUtils#interpret_fhirpath_result_as_boolean, used for response option criteria
    def truthy?(results)
      results.size == 1 && (results.first['type'] != 'boolean' || results.first['element'] == true)
    end

    def evaluate(expression)
      if expression.match?(ITEM_VARIABLE_PATTERN)
        raise TemplateError,
              "The expression '#{expression}' uses %item outside of a ClaimResponse.item or addItem with an " \
              'inclusion-criteria extension.'
      end

      @results[expression] ||= @evaluator.evaluate_fhirpath_results(@request, expression)
    end

    def elements(results)
      results.map { |result| result['element'] }.compact
    end

    # Resources and Bundle entries are copied as they are. Other elements lose extensions not published by HL7.
    def copy_element(result)
      element = result['element']
      return element unless element.is_a?(Hash)
      return element if element.key?('resourceType') || result['type'] == 'Bundle.entry'
      return if result['type'] == 'Extension' && !CustomExtensionRemoval.hl7_extension?(element)

      CustomExtensionRemoval.without_custom_extensions(element)
    end
  end
end
