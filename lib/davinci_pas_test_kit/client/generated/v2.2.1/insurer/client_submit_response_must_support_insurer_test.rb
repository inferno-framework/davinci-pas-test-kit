require_relative '../../../../cross_suite/must_support/must_support_test'

module DaVinciPASTestKit
  module DaVinciPASV221
    class ClientSubmitResponseMustSupportInsurerTest < DaVinciPASTestKit::MustSupportTest
      id :pas_client_v221_submit_response_must_support_insurer
      title 'All must support elements for profile PAS Insurer Organization are observed on $submit responses'
      description %(
        
        PAS clients are required to be able to receive all
        must support elements on instances of all profiles included in `$submit`
        responses, including instances of the PAS Insurer Organization Profile.
        This test checks all identified instances of the PAS Insurer Organization
        Profile on responses sent to the PAS client to ensure that the following
        must support elements are observed:

        * Organization.active
        * Organization.address
        * Organization.address.city
        * Organization.address.country
        * Organization.address.line
        * Organization.address.postalCode
        * Organization.address.state
        * Organization.identifier
        * Organization.identifier:NPI
        * Organization.identifier:PI
        * Organization.identifier:TIN
        * Organization.name
        * Organization.telecom
        * Organization.telecom.system
        * Organization.telecom.value
        * Organization.type
      )
      verifies_requirements 'hl7.fhir.us.davinci-pas_2.2.1@hrex-conf-2'

      config(
        options: {
          resource_type: 'Organization',
          profile_key: 'insurer',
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
