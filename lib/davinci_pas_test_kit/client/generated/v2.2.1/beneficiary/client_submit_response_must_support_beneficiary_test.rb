require_relative '../../../../cross_suite/must_support/must_support_test'

module DaVinciPASTestKit
  module DaVinciPASV221
    class ClientSubmitResponseMustSupportBeneficiaryTest < DaVinciPASTestKit::MustSupportTest
      id :pas_client_v221_submit_response_must_support_beneficiary
      title 'All must support elements for profile PAS Beneficiary Patient are observed on $submit responses'
      description %(
        
        PAS clients are required to be able to receive all
        must support elements on instances of all profiles included in `$submit`
        responses, including instances of the PAS Beneficiary Patient Profile.
        This test checks all identified instances of the PAS Beneficiary Patient
        Profile on responses sent to the PAS client to ensure that the following
        must support elements are observed:

        * Patient.address
        * Patient.address.city
        * Patient.address.country
        * Patient.address.district
        * Patient.address.line
        * Patient.address.postalCode
        * Patient.address.state
        * Patient.birthDate
        * Patient.communication.language
        * Patient.gender
        * Patient.identifier
        * Patient.identifier.system
        * Patient.identifier.value
        * Patient.multipleBirth[x]:multipleBirthInteger
        * Patient.name
        * Patient.name.family
        * Patient.name.given
        * Patient.name.prefix
        * Patient.name.suffix
        * Patient.telecom.system
        * Patient.telecom.use
        * Patient.telecom.value
      )
      verifies_requirements 'hl7.fhir.us.davinci-pas_2.2.1@hrex-conf-2'

      config(
        options: {
          resource_type: 'Patient',
          profile_key: 'beneficiary',
          user_input_validation: true,
          ig_version: 'v2.2.1',
          type: 'response',
          operation: 'submit',
          include_notifications: true
        }
      )
    end
  end
end
