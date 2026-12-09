require_relative '../../../../cross_suite/must_support/must_support_test'

module DaVinciPASTestKit
  module DaVinciPASV221
    class ClientSubmitResponseMustSupportPractitionerRoleTest < DaVinciPASTestKit::MustSupportTest
      id :pas_client_v221_submit_response_must_support_practitioner_role
      title 'All must support elements for profile PAS PractitionerRole are observed on $submit responses'
      description %(
        
        PAS clients are required to be able to receive all
        must support elements on instances of all profiles included in `$submit`
        responses, including instances of the PAS PractitionerRole Profile.
        This test checks all identified instances of the PAS PractitionerRole
        Profile on responses sent to the PAS client to ensure that the following
        must support elements are observed:

        * PractitionerRole.code
        * PractitionerRole.endpoint
        * PractitionerRole.location
        * PractitionerRole.organization
        * PractitionerRole.practitioner
        * PractitionerRole.specialty
        * PractitionerRole.telecom
        * PractitionerRole.telecom.system
        * PractitionerRole.telecom.value
      )
      verifies_requirements 'hl7.fhir.us.davinci-pas_2.2.1@hrex-conf-2'

      config(
        options: {
          resource_type: 'PractitionerRole',
          profile_key: 'practitioner_role',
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
