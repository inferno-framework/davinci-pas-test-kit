# Verifies the suite-level :dtr_qr_bundle validators that the v2.2.1 suites use for DTR
# QuestionnaireResponse Bundles in Claim.supportingInfo - see PasBundleValidation#entry_validation_settings.
RSpec.describe 'Suite :dtr_qr_bundle validator' do # rubocop:disable RSpec/DescribeClass
  {
    'v2.2.1 client' => DaVinciPASTestKit::DaVinciPASV221::ClientSuite,
    'v2.2.1 server' => DaVinciPASTestKit::DaVinciPASV221::ServerSuite
  }.each do |name, suite|
    it "is defined by the #{name} suite and loads DTR 2.2.0" do
      expect(suite.find_validator(:dtr_qr_bundle).igs).to eq(['hl7.fhir.us.davinci-dtr#2.2.0'])
    end
  end

  {
    'v2.0.1 client' => DaVinciPASTestKit::DaVinciPASV201::ClientSuite,
    'v2.0.1 server' => DaVinciPASTestKit::DaVinciPASV201::ServerSuite
  }.each do |name, suite|
    it "is not defined by the #{name} suite" do
      expect { suite.find_validator(:dtr_qr_bundle) }
        .to raise_error(Inferno::Exceptions::ValidatorNotFoundException)
    end
  end
end
