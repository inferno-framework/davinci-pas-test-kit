# Verifies the suite-level :no_custom_extensions validators that the client suites use for
# responses Inferno sends (which may be tester-provided), and the server suites use for the
# tester-provided Subscription, as opposed to the :default validators used for content from the
# system under test, which may contain custom extensions.
RSpec.describe 'Suite :no_custom_extensions validator', :runnable do # rubocop:disable RSpec/DescribeClass
  let(:suite_id) { 'davinci_pas_server_suite_v201' }
  let(:runnable) { instance_double(Inferno::Test, add_message: nil, test_session_id: test_session.id) }
  let(:custom_extension_url) { 'http://example.org/fhir/StructureDefinition/custom-extension' }
  let(:claim_response) do
    FHIR::ClaimResponse.new(
      id: 'claim-response',
      status: 'active',
      use: 'preauthorization',
      outcome: 'complete',
      extension: [{ url: custom_extension_url, valueString: 'custom' }]
    )
  end
  # The message the HL7 validator reports for an extension it can't resolve when
  # custom extensions are not allowed.
  let(:unknown_extension_outcome) do
    {
      outcomes: [{
        issues: [{
          level: 'ERROR',
          location: 'ClaimResponse.extension[0]',
          message: "ClaimResponse.extension[0]: The extension #{custom_extension_url} could not be found " \
                   'so is not allowed here'
        }]
      }],
      sessionId: 'b8cf5547-1dc7-4714-a797-dc2347b93fe2'
    }
  end

  def validation_context_from(request)
    body = JSON.parse(request.body)
    body['validationContext'] || body['cliContext']
  end

  def runnables(runnable)
    [runnable, *runnable.children.flat_map { |child| runnables(child) }]
  end

  # The Subscriptions Test Kit's Subscription conformance test validates the tester-provided Subscription with
  # its own suite's :no_custom_extensions validator, so the PAS suite that uses it must define one.
  it 'is found by the Subscription conformance test in the v2.0.1 server suite' do
    suite = DaVinciPASTestKit::DaVinciPASV201::ServerSuite
    conformance_test = runnables(suite).find do |runnable|
      runnable.id.to_s.end_with?('subscriptions_r4_server_subscription_conformance')
    end

    expect(conformance_test).to_not be_nil
    expect(conformance_test.find_validator(:no_custom_extensions)).to eq(suite.find_validator(:no_custom_extensions))
  end

  {
    'v2.0.1 client' => DaVinciPASTestKit::DaVinciPASV201::ClientSuite,
    'v2.2.1 client' => DaVinciPASTestKit::DaVinciPASV221::ClientSuite,
    'v2.0.1 server' => DaVinciPASTestKit::DaVinciPASV201::ServerSuite,
    'v2.2.1 server' => DaVinciPASTestKit::DaVinciPASV221::ServerSuite
  }.each do |name, suite|
    describe "in the #{name} suite" do
      let(:suite_id) { suite.id }
      let(:no_custom_extensions_validator) { suite.find_validator(:no_custom_extensions) }
      let(:default_validator) { suite.find_validator(:default) }

      # Inferno's default context sends extensions ['any'], so this confirms the empty list
      # overrides it rather than being dropped.
      it 'tells the validator not to allow any extensions beyond those in the loaded IGs' do
        stub_request(:post, validation_url)
          .to_return(status: 200, body: { outcomes: [{ issues: [] }] }.to_json)

        no_custom_extensions_validator.resource_is_valid?(claim_response, nil, runnable,
                                                          add_messages_to_runnable: false)

        expect(a_request(:post, validation_url).with { |req| validation_context_from(req)['extensions'] == [] })
          .to have_been_made.once
      end

      it 'loads the same IGs as the default validator' do
        expect(no_custom_extensions_validator.igs).to eq(default_validator.igs)
      end

      it 'allows any extensions in the default validator used for content from the system under test' do
        stub_request(:post, validation_url)
          .to_return(status: 200, body: { outcomes: [{ issues: [] }] }.to_json)

        default_validator.resource_is_valid?(claim_response, nil, runnable, add_messages_to_runnable: false)

        expect(a_request(:post, validation_url).with { |req| validation_context_from(req)['extensions'] == ['any'] })
          .to have_been_made.once
      end

      it 'does not suppress the unknown extension error' do
        stub_request(:post, validation_url)
          .to_return(status: 200, body: unknown_extension_outcome.to_json)

        result = no_custom_extensions_validator.resource_is_valid?(claim_response, nil, runnable,
                                                                   add_messages_to_runnable: true)

        expect(result).to be(false)
        expect(runnable).to have_received(:add_message)
          .with('error', a_string_including("#{custom_extension_url} could not be found"))
      end
    end
  end
end
