require_relative '../../../../cross_suite/must_support/must_support_test'

module DaVinciPASTestKit
  module DaVinciPASV221
    class ClientSubmitResponseMustSupportCommunicationRequestTest < DaVinciPASTestKit::MustSupportTest
      id :pas_client_v221_submit_response_must_support_communication_request
      title 'All must support elements for profile PAS CommunicationRequest are observed on $submit responses'
      description %(
        
        PAS clients are required to be able to receive all
        must support elements on instances of all profiles included in `$submit`
        responses, including instances of the PAS CommunicationRequest Profile.
        This test checks all identified instances of the PAS CommunicationRequest
        Profile on responses sent to the PAS client to ensure that the following
        must support elements are observed:

        * CommunicationRequest.category
        * CommunicationRequest.extension:serviceLineNumber
        * CommunicationRequest.identifier
        * CommunicationRequest.medium
        * CommunicationRequest.payload
        * CommunicationRequest.payload.content[x]
        * CommunicationRequest.payload.extension:communicatedDiagnosis
        * CommunicationRequest.payload.extension:contentModifier
        * CommunicationRequest.recipient
        * CommunicationRequest.requester
        * CommunicationRequest.sender
      )
      verifies_requirements 'hl7.fhir.us.davinci-pas_2.2.1@hrex-conf-2'

      config(
        options: {
          resource_type: 'CommunicationRequest',
          profile_key: 'communication_request',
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
