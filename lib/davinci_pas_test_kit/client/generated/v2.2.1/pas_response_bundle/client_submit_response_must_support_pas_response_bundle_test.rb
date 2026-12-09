require_relative '../../../../cross_suite/must_support/must_support_test'

module DaVinciPASTestKit
  module DaVinciPASV221
    class ClientSubmitResponseMustSupportPasResponseBundleTest < DaVinciPASTestKit::MustSupportTest
      id :pas_client_v221_submit_response_must_support_pas_response_bundle
      title 'All must support elements for profile PAS Response Bundle are observed on $submit responses'
      description %(
        
        PAS clients are required to be able to receive all
        must support elements on instances of all profiles included in `$submit`
        responses, including instances of the PAS Response Bundle Profile.
        This test checks all identified instances of the PAS Response Bundle
        Profile on responses sent to the PAS client to ensure that the following
        must support elements are observed:

        * Bundle.entry
        * Bundle.entry.fullUrl
        * Bundle.entry.resource
        * Bundle.entry:ClaimResponse
        * Bundle.entry:ClaimResponse.fullUrl
        * Bundle.entry:ClaimResponse.resource
        * Bundle.identifier
        * Bundle.timestamp
      )
      verifies_requirements 'hl7.fhir.us.davinci-pas_2.2.1@hrex-conf-2'

      config(
        options: {
          resource_type: 'Bundle',
          profile_key: 'pas_response_bundle',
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
