require_relative '../../../../lib/davinci_pas_test_kit/client/v2.0.1/urls'

# Exercises the ClaimEndpoint response selection behavior for the must support workflow
RSpec.describe DaVinciPASTestKit::AbstractGatherMustSupportTest, :request do
  let(:suite_id) { 'davinci_pas_client_suite_v201' }

  describe 'must support response selection' do
    let(:session_url_path) { '1234' }
    let(:test) do
      Class.new(described_class) do
        include DaVinciPASTestKit::DaVinciPASV201::URLs

        def suite_id
          'davinci_pas_client_suite_v201'
        end
      end
    end
    let(:results_repo) { Inferno::Repositories::Results.new }
    let(:submit_url) { "/custom/#{suite_id}/#{session_url_path}#{DaVinciPASTestKit::SUBMIT_PATH}" }
    let(:inquire_url) { "/custom/#{suite_id}/#{session_url_path}#{DaVinciPASTestKit::INQUIRE_PATH}" }
    let(:submit_request_json) do
      JSON.parse(File.read(File.join(__dir__, '../../..', 'fixtures', 'conformant_pas_bundle_v110.json')))
    end
    let(:inquire_request_json) do
      JSON.parse(File.read(File.join(__dir__, '../../..', 'fixtures', 'conformant_pas_inquire_bundle_v110.json')))
    end

    def response_bundle(id:, fixture: 'valid_pa_response_bundle.json')
      bundle = JSON.parse(File.read(File.join(__dir__, '../../..', 'fixtures', fixture)))
      bundle['entry'][0]['resource']['id'] = id
      bundle
    end

    def wrapped_response_bundle(id:, criteria:, fixture: 'valid_pa_response_bundle.json')
      { 'criteria' => criteria, 'bundle' => response_bundle(id:, fixture:) }
    end

    def stub_fhirpath_service(expression, results)
      stub_request(:post, "#{ENV.fetch('FHIRPATH_URL')}/evaluate")
        .with(query: { 'path' => expression })
        .to_return(status: 200, body: results.to_json)
    end

    def returned_claim_response
      FHIR.from_contents(last_response.body).entry[0].resource
    end

    # Warnings recorded on the waiting test's result, which is where the tester sees them
    def result_warnings(result)
      Inferno::Repositories::Messages.new.messages_for_result(result.id)
        .select { |message| message.type == 'warning' }
        .map(&:message)
    end

    it 'returns a tester-provided response given as a single bare bundle' do
      inputs = { session_url_path:, ms_submit_responses: response_bundle(id: 'single-bundle').to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      post_json(submit_url, submit_request_json)

      expect(last_response.status).to be(200)
      expect(returned_claim_response.id).to eq('single-bundle')
    end

    it 'returns a tester-provided response given as a single wrapper object' do
      inputs = { session_url_path:,
                 ms_submit_responses: wrapped_response_bundle(id: 'wrapped-bundle', criteria: nil).to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      post_json(submit_url, submit_request_json)

      expect(last_response.status).to be(200)
      expect(returned_claim_response.id).to eq('wrapped-bundle')
    end

    it 'returns the bundle of the first entry when no entries specify criteria' do
      responses = [response_bundle(id: 'first'), response_bundle(id: 'second')]
      inputs = { session_url_path:, ms_submit_responses: responses.to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      post_json(submit_url, submit_request_json)

      expect(returned_claim_response.id).to eq('first')
    end

    it 'falls through to a bare bundle when earlier wrapper criteria do not match' do
      responses = [wrapped_response_bundle(id: 'for-later-requests', criteria: { 'requestRange' => '2-9' }),
                   response_bundle(id: 'fallback')]
      inputs = { session_url_path:, ms_submit_responses: responses.to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      post_json(submit_url, submit_request_json)

      expect(returned_claim_response.id).to eq('fallback')
    end

    # Request numbering relies on the URLs of previously persisted requests, which are built
    # from REQUEST_PATH. Puma sets it in production, but Rack::Test does not, so it must be
    # supplied explicitly for the persisted requests to be countable.
    def post_json_with_request_path(url, json)
      post(url, json.to_json, 'CONTENT_TYPE' => 'application/json', 'REQUEST_PATH' => url)
    end

    it 'selects bundles by request range across successive requests' do
      responses = [wrapped_response_bundle(id: 'for-request-1', criteria: { 'requestRange' => '1' }),
                   wrapped_response_bundle(id: 'for-later-requests', criteria: { 'requestRange' => '2-3' })]
      inputs = { session_url_path:, ms_submit_responses: responses.to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      post_json_with_request_path(submit_url, submit_request_json)
      expect(returned_claim_response.id).to eq('for-request-1')

      post_json_with_request_path(submit_url, submit_request_json)
      expect(returned_claim_response.id).to eq('for-later-requests')
    end

    it 'selects the first entry whose fhirpath criteria evaluate to true against the request' do
      responses = [wrapped_response_bundle(id: 'not-selected',
                                           criteria: { 'fhirpath' => 'Bundle.identifier.exists()' }),
                   wrapped_response_bundle(id: 'selected', criteria: { 'fhirpath' => 'Bundle.id.exists()' })]
      inputs = { session_url_path:, ms_submit_responses: responses.to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      stub_fhirpath_service('Bundle.identifier.exists()', [{ type: 'boolean', element: false }])
      stub_fhirpath_service('Bundle.id.exists()', [{ type: 'boolean', element: true }])
      post_json(submit_url, submit_request_json)

      expect(returned_claim_response.id).to eq('selected')
    end

    it 'returns only the inner bundle of a selected wrapper' do
      responses = [wrapped_response_bundle(id: 'with-criteria', criteria: { 'requestRange' => '1-9' })]
      inputs = { session_url_path:, ms_submit_responses: responses.to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      post_json(submit_url, submit_request_json)

      expect(returned_claim_response.id).to eq('with-criteria')
      returned = JSON.parse(last_response.body)
      expect(returned['resourceType']).to eq('Bundle')
      expect(returned).to_not have_key('criteria')
      expect(returned).to_not have_key('bundle')
    end

    it 'replaces {{fhirpath}} tokens with values evaluated against the request' do
      bundle = response_bundle(id: 'token-bundle')
      bundle['entry'][0]['resource']['preAuthRef'] = '{{Bundle.entry.first().resource.id}}'
      inputs = { session_url_path:, ms_submit_responses: bundle.to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      stub_fhirpath_service('Bundle.entry.first().resource.id',
                            [{ type: 'string', element: 'ReferralAuthorizationExample' }])
      post_json(submit_url, submit_request_json)

      expect(returned_claim_response.preAuthRef).to eq('ReferralAuthorizationExample')
    end

    it 'keeps the returned bundle parseable with consistent references after token replacement' do
      token = '{{Bundle.entry.first().resource.id}}'
      bundle = response_bundle(id: 'consistency-bundle')
      patient_entry = bundle['entry'].find { |e| e['resource']['resourceType'] == 'Patient' }
      patient_entry['fullUrl'] = "https://example.org/fhir/Patient/#{token}"
      patient_entry['resource']['id'] = token
      bundle['entry'][0]['resource']['patient']['reference'] = "Patient/#{token}"
      inputs = { session_url_path:, ms_submit_responses: { 'bundle' => bundle }.to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      stub_fhirpath_service('Bundle.entry.first().resource.id',
                            [{ type: 'string', element: 'ReferralAuthorizationExample' }])
      post_json(submit_url, submit_request_json)

      returned = FHIR.from_contents(last_response.body)
      expect(returned).to be_a(FHIR::Bundle)
      full_urls = returned.entry.map(&:fullUrl)
      expect(full_urls.uniq.length).to eq(full_urls.length)
      returned_patient = returned.entry.find { |e| e.resource.resourceType == 'Patient' }
      expect(returned_patient.fullUrl).to eq('https://example.org/fhir/Patient/ReferralAuthorizationExample')
      expect(returned_patient.resource.id).to eq('ReferralAuthorizationExample')
      expect(returned.entry[0].resource.patient.reference).to eq('Patient/ReferralAuthorizationExample')
    end

    it 'skips an entry with an invalid request range and continues to later entries' do
      responses = [wrapped_response_bundle(id: 'bad-range', criteria: { 'requestRange' => '3-2' }),
                   response_bundle(id: 'fallback')]
      inputs = { session_url_path:, ms_submit_responses: responses.to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      post_json(submit_url, submit_request_json)

      expect(last_response.status).to be(200)
      expect(returned_claim_response.id).to eq('fallback')
      expect(result_warnings(result)).to contain_exactly(
        a_string_matching(/Invalid requestRange criteria "3-2"\. The corresponding Bundle was not selected/)
      )
    end

    it 'records a warning about the same invalid input only once across requests' do
      responses = [wrapped_response_bundle(id: 'bad-range', criteria: { 'requestRange' => '3-2' }),
                   response_bundle(id: 'fallback')]
      inputs = { session_url_path:, ms_submit_responses: responses.to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      post_json(submit_url, submit_request_json)
      post_json(submit_url, submit_request_json)

      expect(returned_claim_response.id).to eq('fallback')
      expect(result_warnings(result).length).to eq(1)
    end

    it 'generates a default response when the FHIRPath service returns an error during criteria evaluation' do
      responses = [wrapped_response_bundle(id: 'needs-fhirpath', criteria: { 'fhirpath' => 'Bundle.id.exists()' })]
      inputs = { session_url_path:, ms_submit_responses: responses.to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      stub_request(:post, "#{ENV.fetch('FHIRPATH_URL')}/evaluate")
        .with(query: { 'path' => 'Bundle.id.exists()' })
        .to_return(status: 500, body: 'internal error')
      post_json(submit_url, submit_request_json)

      expect(last_response.status).to be(200)
      expect(returned_claim_response).to be_a(FHIR::ClaimResponse)
      expect(returned_claim_response.id).to_not eq('needs-fhirpath')
      expect(result_warnings(result)).to contain_exactly(
        a_string_matching(
          /Inferno will generate a default response.*HTTP 500 for query 'Bundle.id.exists\(\)': internal error/
        )
      )
    end

    it 'generates a default response when the FHIRPath service cannot be reached' do
      responses = [wrapped_response_bundle(id: 'needs-fhirpath', criteria: { 'fhirpath' => 'Bundle.id.exists()' })]
      inputs = { session_url_path:, ms_submit_responses: responses.to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      stub_request(:post, "#{ENV.fetch('FHIRPATH_URL')}/evaluate")
        .with(query: { 'path' => 'Bundle.id.exists()' })
        .to_raise(Faraday::ConnectionFailed.new('connection refused'))
      post_json(submit_url, submit_request_json)

      expect(last_response.status).to be(200)
      expect(returned_claim_response).to be_a(FHIR::ClaimResponse)
      expect(result_warnings(result)).to contain_exactly(
        a_string_matching(/FHIRPath service request for query 'Bundle.id.exists\(\)' failed: connection refused/)
      )
    end

    it 'generates a default response when the FHIRPath service fails during token replacement' do
      bundle = response_bundle(id: 'token-bundle')
      bundle['entry'][0]['resource']['preAuthRef'] = '{{Bundle.id}}'
      inputs = { session_url_path:, ms_submit_responses: bundle.to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      stub_request(:post, "#{ENV.fetch('FHIRPATH_URL')}/evaluate")
        .with(query: { 'path' => 'Bundle.id' })
        .to_return(status: 500, body: 'internal error')
      post_json(submit_url, submit_request_json)

      expect(last_response.status).to be(200)
      expect(returned_claim_response).to be_a(FHIR::ClaimResponse)
      expect(returned_claim_response.id).to_not eq('token-bundle')
      expect(result_warnings(result)).to contain_exactly(
        a_string_matching(/HTTP 500 for query 'Bundle.id': internal error/)
      )
    end

    it 'serves token values that contain double quotes' do
      bundle = response_bundle(id: 'token-bundle')
      bundle['entry'][0]['resource']['preAuthRef'] = '{{Bundle.id}}'
      inputs = { session_url_path:, ms_submit_responses: bundle.to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      stub_fhirpath_service('Bundle.id', [{ type: 'string', element: 'value with "quotes"' }])
      post_json(submit_url, submit_request_json)

      expect(returned_claim_response.id).to eq('token-bundle')
      expect(returned_claim_response.preAuthRef).to eq('value with "quotes"')
      expect(result_warnings(result)).to be_empty
    end

    it 'inserts whole elements and spliced entries from the request for whole-value tokens' do
      bundle = response_bundle(id: 'object-bundle')
      bundle['entry'][0]['resource']['identifier'] = ['{{Bundle.entry.resource.ofType(Claim).identifier}}']
      bundle['entry'] = [bundle['entry'][0], '{{Bundle.entry.where(resource is Patient)}}']
      inputs = { session_url_path:, ms_submit_responses: bundle.to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      claim = submit_request_json['entry'].find { |e| e['resource']['resourceType'] == 'Claim' }['resource']
      patient_entry = submit_request_json['entry'].find { |e| e['resource']['resourceType'] == 'Patient' }
      stub_fhirpath_service('Bundle.entry.resource.ofType(Claim).identifier',
                            claim['identifier'].map { |identifier| { type: 'Identifier', element: identifier } })
      stub_fhirpath_service('Bundle.entry.where(resource is Patient)',
                            [{ type: 'Bundle.entry', element: patient_entry }])
      post_json(submit_url, submit_request_json)

      returned = FHIR.from_contents(last_response.body)
      # The ClaimResponse's other references are copied too, without copying the Patient again
      expect(returned.entry.map { |e| e.resource.resourceType })
        .to eq(%w[ClaimResponse Patient Organization Organization Practitioner])
      expect(returned.entry[1].fullUrl).to eq(patient_entry['fullUrl'])
      expect(returned_claim_response.identifier.map(&:value)).to eq(claim['identifier'].map { |i| i['value'] })
      expect(result_warnings(result)).to be_empty
    end

    it 'generates a default response with a warning when the template is malformed' do
      bundle = response_bundle(id: 'malformed-template-bundle')
      criteria = { 'url' => DaVinciPASTestKit::ResponseTemplate::INCLUSION_CRITERIA_URL }
      bundle['entry'][0]['resource']['item'] = [{ 'extension' => [criteria] }]
      inputs = { session_url_path:, ms_submit_responses: bundle.to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      post_json(submit_url, submit_request_json)

      expect(last_response.status).to be(200)
      expect(returned_claim_response.id).to_not eq('malformed-template-bundle')
      expect(result_warnings(result)).to contain_exactly(
        a_string_matching(/Unable to instantiate a tester-provided response.*must have a valueExpression/)
      )
    end

    it 'serves tester-provided bundles when the request URL includes a query string' do
      inputs = { session_url_path:, ms_submit_responses: response_bundle(id: 'query-string-bundle').to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      post_json("#{submit_url}?foo=bar", submit_request_json)

      expect(last_response.status).to be(200)
      expect(returned_claim_response.id).to eq('query-string-bundle')
    end

    it 'generates a default response when no provided entry matches' do
      responses = [wrapped_response_bundle(id: 'never-selected', criteria: { 'requestRange' => '5' })]
      inputs = { session_url_path:, ms_submit_responses: responses.to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      post_json(submit_url, submit_request_json)

      expect(last_response.status).to be(200)
      expect(returned_claim_response).to be_a(FHIR::ClaimResponse)
      expect(returned_claim_response.id).to_not eq('never-selected')
    end

    it 'generates a default response with a warning when the input is not parseable' do
      inputs = { session_url_path:, ms_submit_responses: 'not json' }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      post_json(submit_url, submit_request_json)

      expect(last_response.status).to be(200)
      expect(returned_claim_response).to be_a(FHIR::ClaimResponse)
      expect(result_warnings(result)).to contain_exactly(
        a_string_matching(
          /default response: The 'Must Support \$submit Response Bundles' input is not valid JSON\./
        )
      )
    end

    it 'serves tester-provided bundles for inquire requests' do
      responses = [response_bundle(id: 'inquire-bundle', fixture: 'valid_pa_inquire_response_bundle.json')]
      inputs = { session_url_path:, ms_inquire_responses: responses.to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      post_json(inquire_url, inquire_request_json)

      expect(last_response.status).to be(200)
      expect(returned_claim_response.id).to eq('inquire-bundle')
    end

    it 'serves tester-provided Parameters for inquire requests, keeping their content' do
      parameter_extension = { 'url' => 'http://example.org/fhir/StructureDefinition/custom', 'valueString' => 'test' }
      parameters = {
        'resourceType' => 'Parameters',
        'parameter' => [{ 'name' => 'return', 'extension' => [parameter_extension],
                          'resource' => response_bundle(id: 'inquire-parameters',
                                                        fixture: 'valid_pa_inquire_response_bundle.json') }]
      }
      inputs = { session_url_path:, ms_inquire_responses: [parameters].to_json }
      result = run(test, inputs)
      expect(result.result).to eq('wait')

      post_json(inquire_url, inquire_request_json)

      expect(last_response.status).to be(200)
      returned = FHIR.from_contents(last_response.body)
      expect(returned).to be_a(FHIR::Parameters)
      expect(returned.parameter.first.extension.map(&:url)).to eq([parameter_extension['url']])
      expect(returned.parameter.first.resource.entry[0].resource.id).to eq('inquire-parameters')
      expect(result_warnings(result)).to be_empty
    end
  end

  describe 'single tester-provided response (non must support workflow)' do
    let(:session_url_path) { '1234' }
    let(:test) do
      Class.new(DaVinciPASTestKit::AbstractApprovalSubmitTest) do
        include DaVinciPASTestKit::DaVinciPASV201::URLs

        def suite_id
          'davinci_pas_client_suite_v201'
        end
      end
    end
    let(:submit_url) { "/custom/#{suite_id}/#{session_url_path}#{DaVinciPASTestKit::SUBMIT_PATH}" }
    let(:submit_request_json) do
      JSON.parse(File.read(File.join(__dir__, '../../..', 'fixtures', 'conformant_pas_bundle_v110.json')))
    end
    let(:response_json) do
      JSON.parse(File.read(File.join(__dir__, '../../..', 'fixtures', 'valid_pa_response_bundle.json')))
    end

    def returned_claim_response
      FHIR.from_contents(last_response.body).entry[0].resource
    end

    def result_warnings(result)
      Inferno::Repositories::Messages.new.messages_for_result(result.id)
        .select { |message| message.type == 'warning' }
        .map(&:message)
    end

    it 'serves the provided response when it contains no tokens' do
      response_json['entry'][0]['resource']['id'] = 'approval-bundle'
      result = run(test, session_url_path:, approval_json_response: response_json.to_json)
      expect(result.result).to eq('wait')

      post_json(submit_url, submit_request_json)

      expect(last_response.status).to be(200)
      expect(returned_claim_response.id).to eq('approval-bundle')
    end

    it 'replaces {{fhirpath}} tokens in the provided response' do
      response_json['entry'][0]['resource']['preAuthRef'] = '{{Bundle.entry.first().resource.id}}'
      result = run(test, session_url_path:, approval_json_response: response_json.to_json)
      expect(result.result).to eq('wait')

      stub_request(:post, "#{ENV.fetch('FHIRPATH_URL')}/evaluate")
        .with(query: { 'path' => 'Bundle.entry.first().resource.id' })
        .to_return(status: 200, body: [{ type: 'string', element: 'ReferralAuthorizationExample' }].to_json)
      post_json(submit_url, submit_request_json)

      expect(returned_claim_response.preAuthRef).to eq('ReferralAuthorizationExample')
    end

    it 'generates a default response with a warning when a token is not within a JSON string' do
      # The response tests check their input is valid JSON before waiting, so this covers one that doesn't
      unchecked_test = Class.new(test) do
        def assert_valid_json(*); end
      end
      response_text = response_json.to_json.sub('"preauthorization"', '{{Bundle.entry.first().resource.use}}')
      result = run(unchecked_test, session_url_path:, approval_json_response: response_text)
      expect(result.result).to eq('wait')

      post_json(submit_url, submit_request_json)

      expect(last_response.status).to be(200)
      expect(returned_claim_response).to be_a(FHIR::ClaimResponse)
      expect(result_warnings(result)).to contain_exactly(
        a_string_matching(/Unable to use the selected tester-provided response.*it is not valid JSON\./)
      )
    end

    it 'generates a default response with a warning when the FHIRPath service fails during token replacement' do
      response_json['entry'][0]['resource']['id'] = 'approval-bundle'
      response_json['entry'][0]['resource']['preAuthRef'] = '{{Bundle.id}}'
      result = run(test, session_url_path:, approval_json_response: response_json.to_json)
      expect(result.result).to eq('wait')

      stub_request(:post, "#{ENV.fetch('FHIRPATH_URL')}/evaluate")
        .with(query: { 'path' => 'Bundle.id' })
        .to_return(status: 500, body: 'internal error')
      post_json(submit_url, submit_request_json)

      expect(last_response.status).to be(200)
      expect(returned_claim_response).to be_a(FHIR::ClaimResponse)
      expect(returned_claim_response.id).to_not eq('approval-bundle')
      expect(result_warnings(result)).to contain_exactly(
        a_string_matching(/Unable to instantiate a tester-provided response.*HTTP 500 for query 'Bundle.id'/)
      )
    end
  end
end
