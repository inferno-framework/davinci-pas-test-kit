require_relative 'pas_constants'

module DaVinciPASTestKit
  # Checks DTR's information-origin invariant dtrx-1 on the QuestionnaireResponses in a v2.2 request or
  # response Bundle (the dtrx-1 suppression applies to both).
  # The validator only has DTR 2.1.0's dtrx-1 (see V221_PACKAGE_CONFLICT_SUPPRESSIONS), which doesn't
  # accept DTR 2.2.0's auto-client and auto-server, so that error is suppressed and this check reports
  # the real failures instead. It treats DTR 2.1.0's auto and DTR 2.2.0's auto-client and auto-server
  # as automatic, so an answer fails only if it fails dtrx-1 in both versions.
  # See https://hl7.org/fhir/us/davinci-dtr/2.2.0/StructureDefinition-information-origin.html
  # Remove together with the dtrx-1 suppression in V221_PACKAGE_CONFLICT_SUPPRESSIONS (#116).
  module DtrInformationOriginConstraint
    # @param resource [FHIR::Model] A Bundle entry. Checks it if it's a QuestionnaireResponse, the
    #   QuestionnaireResponses it contains, and, for a Bundle (such as a DTR QuestionnaireResponse
    #   Bundle), its entries at any depth.
    # @param version [String] The IG version.
    # @return [Array<Hash>] Error message hashes for each information-origin that fails dtrx-1.
    def information_origin_constraint_messages(resource, version)
      return [] unless PASConstants.pas_v2_2?(version)

      questionnaire_responses_with_labels(resource).flat_map do |questionnaire_response, label, path_prefix|
        information_origins(questionnaire_response.item, path_prefix).filter_map do |extension, location|
          information_origin_message(extension, label, location)
        end
      end
    end

    private

    # Each QuestionnaireResponse with the "ResourceType/id" and path prefix the validator uses for it.
    def questionnaire_responses_with_labels(resource)
      return [] if resource.nil?

      questionnaire_responses_in(resource, resource_label(resource), resource.resourceType)
    end

    # The resource itself, its contained resources, and, for a Bundle, its entries at any depth, since the
    # validator's dtrx-1 error is suppressed at any depth. `path` is the validator's path to the resource.
    def questionnaire_responses_in(resource, label, path)
      own = resource.resourceType == 'QuestionnaireResponse' ? [[resource, label, path]] : []
      own + contained_questionnaire_responses(resource, label, path) +
        bundle_entry_questionnaire_responses(resource, label, path)
    end

    def contained_questionnaire_responses(resource, label, path)
      return [] unless resource.respond_to?(:contained)

      Array(resource.contained).each_with_index.filter_map do |contained, index|
        next unless contained&.resourceType == 'QuestionnaireResponse'

        [contained, label, "#{path}.contained[#{index}]/*#{resource_label(contained)}*/"]
      end
    end

    def bundle_entry_questionnaire_responses(resource, label, path)
      return [] unless resource.resourceType == 'Bundle'

      Array(resource.entry).each_with_index.flat_map do |entry, index|
        entry_resource = entry.resource
        next [] if entry_resource.nil?

        questionnaire_responses_in(entry_resource, label,
                                   "#{path}.entry[#{index}].resource/*#{resource_label(entry_resource)}*/")
      end
    end

    # information-origin extensions on QuestionnaireResponse.item.answer (its only context), at any depth.
    def information_origins(items, path)
      Array(items).each_with_index.flat_map do |item, item_index|
        item_path = "#{path}.item[#{item_index}]"
        answer_origins = Array(item.answer).each_with_index.flat_map do |answer, answer_index|
          answer_path = "#{item_path}.answer[#{answer_index}]"
          origins = Array(answer.extension).each_with_index.filter_map do |extension, extension_index|
            next unless extension.url == PASConstants::DTR_INFORMATION_ORIGIN_EXTENSION_URL

            [extension, "#{answer_path}.extension[#{extension_index}]"]
          end
          origins + information_origins(answer.item, answer_path)
        end
        answer_origins + information_origins(item.item, item_path)
      end
    end

    def information_origin_message(extension, label, location)
      sub_extensions = Array(extension.extension)
      source = sub_extensions.find { |sub| sub.url == 'source' }&.valueCode
      author_present = sub_extensions.any? { |sub| sub.url == 'author' }
      return if PASConstants::DTR_AUTOMATIC_INFORMATION_ORIGIN_SOURCES.include?(source) != author_present

      # A missing source with an author passes above (not automatic, has an author), so this is the only
      # missing-source case.
      found = if source.blank?
                'no `source` and no `author`'
              else
                "`source` `#{source}` #{author_present ? 'with' : 'without'} an `author`"
              end
      { type: 'error',
        message: "#{label}: #{location}: `information-origin` invariant dtrx-1 failed: if `source` is `override` " \
                 'or `manual` then an `author` SHALL be supplied, otherwise `author` is prohibited (only `auto`, ' \
                 "`auto-client` and `auto-server` count as automatic). Found #{found}." }
    end

    def resource_label(resource)
      resource.id.present? ? "#{resource.resourceType}/#{resource.id}" : resource.resourceType
    end
  end
end
