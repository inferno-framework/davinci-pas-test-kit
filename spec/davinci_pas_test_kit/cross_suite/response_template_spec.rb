require_relative '../../../lib/davinci_pas_test_kit/cross_suite/response_template'

RSpec.describe DaVinciPASTestKit::ResponseTemplate do
  let(:request_bundle) { FHIR::Bundle.new(id: 'example-request') }
  let(:results) { {} }
  # Results are given as elements, or as typed(...) for results whose FHIR type matters
  let(:evaluator) do
    expressions = results
    Class.new do
      define_method(:evaluate_fhirpath_results) do |_resource, expression|
        raise "unexpected expression: #{expression}" unless expressions.key?(expression)

        expressions[expression].map do |result|
          next result.transform_keys(&:to_s) if result.is_a?(Hash) && result.key?(:type)

          { 'type' => 'test', 'element' => result }
        end
      end
    end.new
  end

  def typed(type, element)
    { type:, element: }
  end

  def instantiate(template)
    described_class.new(request_bundle, evaluator).instantiate(template)
  end

  describe 'tokens within longer strings' do
    it 'joins primitive results with commas and drops complex results' do
      results['Bundle.entry.resource.id'] = ['a', { 'key' => 'value' }, 2, true]

      expect(instantiate('text' => 'ids: {{Bundle.entry.resource.id}}.'))
        .to eq('text' => 'ids: a,2,true.')
    end

    it 'leaves strings without tokens unchanged' do
      expect(instantiate('id' => 'static', 'count' => 1)).to eq('id' => 'static', 'count' => 1)
    end
  end

  describe 'whole-value tokens' do
    it 'inserts single results with their type' do
      results['Bundle.id'] = ['example-request']
      results['Bundle.total'] = [2]
      results['Bundle.exists()'] = [true]
      results['Bundle.identifier'] = [{ 'value' => 'abc' }]

      template = { 'id' => '{{Bundle.id}}', 'total' => '{{Bundle.total}}', 'flag' => '{{Bundle.exists()}}',
                   'identifier' => '{{Bundle.identifier}}' }

      expect(instantiate(template)).to eq('id' => 'example-request', 'total' => 2, 'flag' => true,
                                          'identifier' => { 'value' => 'abc' })
    end

    it 'turns several results for an object element into an array' do
      results['Bundle.entry.fullUrl'] = %w[a b]

      expect(instantiate('urls' => '{{Bundle.entry.fullUrl}}')).to eq('urls' => %w[a b])
    end

    it 'removes object elements with no results' do
      results['Bundle.nothing'] = []

      expect(instantiate('id' => 'kept', 'missing' => '{{Bundle.nothing}}')).to eq('id' => 'kept')
    end

    it 'splices every result into an array in place of the token' do
      results['Bundle.entry'] = [{ 'fullUrl' => 'a' }, { 'fullUrl' => 'b' }]
      results['Bundle.nothing'] = []

      template = { 'entry' => [{ 'fullUrl' => 'first' }, '{{Bundle.entry}}', '{{Bundle.nothing}}', 'last'] }

      expect(instantiate(template))
        .to eq('entry' => [{ 'fullUrl' => 'first' }, { 'fullUrl' => 'a' }, { 'fullUrl' => 'b' }, 'last'])
    end

    it 'removes arrays left empty' do
      results['Bundle.nothing'] = []

      expect(instantiate('id' => 'kept', 'entry' => ['{{Bundle.nothing}}'])).to eq('id' => 'kept')
    end

    it 'removes custom extensions from copied data types but not from resources or entries' do
      custom = { 'url' => 'http://example.org/custom', 'valueString' => 'x' }
      hl7 = { 'url' => 'http://hl7.org/fhir/us/davinci-pas/StructureDefinition/extension-x', 'valueString' => 'y' }
      results['identifier'] = [{ 'extension' => [custom, hl7], 'value' => '1',
                                 'assigner' => { 'extension' => [custom], 'display' => 'z' } }]
      results['resource'] = [{ 'resourceType' => 'Patient', 'extension' => [custom] }]
      entry = { 'fullUrl' => 'a', 'resource' => { 'resourceType' => 'Patient', 'extension' => [custom] } }
      results['entry'] = [typed('Bundle.entry', entry)]
      parameter = { 'name' => 'p', 'resource' => { 'resourceType' => 'Patient' }, 'extension' => [custom] }
      results['parameter'] = [typed('Parameters.parameter', parameter)]

      instantiated = instantiate('identifier' => ['{{identifier}}'], 'contained' => ['{{resource}}'],
                                 'entry' => ['{{entry}}'], 'parameter' => ['{{parameter}}'])

      expect(instantiated['identifier']).to eq([{ 'extension' => [hl7], 'value' => '1',
                                                  'assigner' => { 'display' => 'z' } }])
      expect(instantiated['contained']).to eq(results['resource'])
      expect(instantiated['entry']).to eq([entry])
      expect(instantiated['parameter']).to eq([parameter.except('extension')])
    end

    it 'copies only HL7 extensions when extensions themselves are copied' do
      custom = { 'url' => 'http://example.org/custom', 'valueString' => 'x' }
      hl7 = { 'url' => 'http://hl7.org/fhir/us/davinci-pas/StructureDefinition/extension-x', 'valueString' => 'y' }
      results['Bundle.entry.resource.ofType(Claim).extension'] = [typed('Extension', custom), typed('Extension', hl7)]

      expect(instantiate('extension' => ['{{Bundle.entry.resource.ofType(Claim).extension}}']))
        .to eq('extension' => [hl7])
    end

    it 'evaluates each expression once' do
      calls = Hash.new(0)
      counting_evaluator = Class.new do
        define_method(:evaluate_fhirpath_results) do |_resource, expression|
          calls[expression] += 1
          [{ 'type' => 'string', 'element' => 'value' }]
        end
      end.new

      described_class.new(request_bundle, counting_evaluator)
        .instantiate('a' => '{{Bundle.id}}', 'b' => ['{{Bundle.id}}'], 'c' => 'x {{Bundle.id}}')

      expect(calls).to eq('Bundle.id' => 1)
    end
  end

  describe 'ClaimResponse items with inclusion criteria' do
    let(:request_bundle) do
      claim = FHIR::Claim.new(item: [{ sequence: 1 }, { sequence: 2 }, { sequence: 3 }])
      FHIR::Bundle.new(entry: [{ resource: claim }])
    end
    let(:criteria_url) { described_class::INCLUSION_CRITERIA_URL }

    def claim_item(index)
      "(%resource.entry.resource.ofType(Claim).item)[#{index}]"
    end

    def criteria(expression)
      { 'url' => criteria_url, 'valueExpression' => { 'language' => 'text/fhirpath', 'expression' => expression } }
    end

    def claim_response(items, key = 'item')
      { 'resourceType' => 'ClaimResponse', key => items }
    end

    it 'adds a copy for each Claim item that meets the criteria, with %item referring to it' do
      results["#{claim_item(0)}.sequence > 1"] = [typed('boolean', false)]
      results["#{claim_item(1)}.sequence > 1"] = [typed('boolean', true)]
      results["#{claim_item(2)}.sequence > 1"] = [typed('boolean', true)]
      results["#{claim_item(1)}.sequence"] = [2]
      results["#{claim_item(2)}.sequence"] = [3]
      other = { 'url' => 'http://hl7.org/fhir/us/davinci-pas/StructureDefinition/extension-x', 'valueString' => 'y' }
      item = { 'extension' => [criteria('%item.sequence > 1'), other], 'itemSequence' => '{{%item.sequence}}' }

      expect(instantiate(claim_response([item]))).to eq(
        claim_response([{ 'extension' => [other], 'itemSequence' => 2 },
                        { 'extension' => [other], 'itemSequence' => 3 }])
      )
    end

    it 'keeps items without criteria once, in template order, and applies criteria to addItem' do
      3.times { |index| results["#{claim_item(index)}.exists()"] = [typed('boolean', index.zero?)] }
      template = claim_response([{ 'note' => 'first' }, { 'extension' => [criteria('%item.exists()')] },
                                 { 'note' => 'last' }], 'addItem')

      expect(instantiate(template)).to eq(claim_response([{ 'note' => 'first' }, {}, { 'note' => 'last' }],
                                                         'addItem'))
    end

    it 'includes an item only for criteria with a single true or non-boolean result' do
      results["#{claim_item(0)}.a"] = [typed('string', 'x')]
      results["#{claim_item(1)}.a"] = [typed('string', 'x'), typed('string', 'y')]
      results["#{claim_item(2)}.a"] = []
      results["#{claim_item(0)}.sequence"] = [1]
      item = { 'extension' => [criteria('%item.a')], 'itemSequence' => '{{%item.sequence}}' }

      expect(instantiate(claim_response([item]))).to eq(claim_response([{ 'itemSequence' => 1 }]))
    end

    it 'removes the element when no Claim item meets the criteria' do
      3.times { |index| results["#{claim_item(index)}.exists()"] = [typed('boolean', false)] }

      expect(instantiate(claim_response([{ 'extension' => [criteria('%item.exists()')] }])))
        .to eq('resourceType' => 'ClaimResponse')
    end

    it 'selects the items of a ClaimResponse nested in a Bundle, as in a full-resource notification' do
      3.times { |index| results["#{claim_item(index)}.exists()"] = [typed('boolean', index.zero?)] }
      nested = { 'resourceType' => 'Bundle',
                 'entry' => [{ 'resource' => claim_response([{ 'extension' => [criteria('%item.exists()')],
                                                               'note' => 'selected' }]) }] }
      template = { 'resourceType' => 'Bundle', 'entry' => [{ 'resource' => nested }] }

      expect(instantiate(template).dig('entry', 0, 'resource', 'entry', 0, 'resource'))
        .to eq(claim_response([{ 'note' => 'selected' }]))
    end

    it 'raises a TemplateError for inclusion criteria anywhere else' do
      expect { instantiate('item' => [{ 'extension' => [criteria('true')] }]) }
        .to raise_error(described_class::TemplateError, /only supported on ClaimResponse.item and/)
      nested = { 'extension' => [criteria('true')], 'detail' => [{ 'extension' => [criteria('true')] }] }
      results['true'] = [typed('boolean', true)]
      expect { instantiate(claim_response([nested])) }
        .to raise_error(described_class::TemplateError, /only supported on ClaimResponse.item and/)
    end

    it 'raises a TemplateError for inclusion criteria without an expression' do
      extension = { 'url' => criteria_url, 'valueString' => 'true' }

      expect { instantiate(claim_response([{ 'extension' => [extension] }])) }
        .to raise_error(described_class::TemplateError, /must have a valueExpression.*found {"valueString":"true"}/)
    end

    it 'raises a TemplateError for %item outside of an item with inclusion criteria' do
      expect { instantiate(claim_response([{ 'itemSequence' => '{{%item.sequence}}' }])) }
        .to raise_error(described_class::TemplateError, /uses %item outside of a ClaimResponse.item or addItem/)
    end
  end

  it 'raises a TemplateError when the template is not an object' do
    expect { described_class.new(request_bundle, evaluator).instantiate([]) }
      .to raise_error(described_class::TemplateError, /must be a JSON object/)
  end

  describe '.template?' do
    it 'detects tokens and inclusion criteria' do
      expect(described_class.template?('{"id":"{{Bundle.id}}"}')).to be(true)
      criteria = { 'extension' => [{ 'url' => described_class::INCLUSION_CRITERIA_URL }] }
      expect(described_class.template?(criteria.to_json)).to be(true)
      expect(described_class.template?('{"id":"static"}')).to be(false)
    end
  end
end
