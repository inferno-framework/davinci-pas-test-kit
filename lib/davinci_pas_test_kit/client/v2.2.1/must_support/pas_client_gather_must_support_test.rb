require_relative '../../abstract_gather_must_support_test'
require_relative '../../pended_response_detection'
require_relative '../../subscription_setup_requirement'
require_relative '../../client_input_descriptions'
require_relative '../../../cross_suite/response_selection_utils'
require_relative '../../../cross_suite/response_template'
require_relative '../urls'

module DaVinciPASTestKit
  module DaVinciPASV221
    class PASClientGatherMustSupportTest < AbstractGatherMustSupportTest
      include URLs
      include SubscriptionSetupRequirement

      id :pas_client_v221_gather_must_support

      input :ms_submit_notifications,
            title: 'Must Support Notification Bundles',
            type: 'textarea',
            optional: true,
            description: MS_NOTIFICATIONS_INPUT_DESCRIPTION
      input :client_endpoint_access_token,
            optional: true,
            title: 'Client Notification Access Token',
            description: %(
              The bearer token that Inferno will send on requests to the PAS client's rest-hook notification
              endpoint when notifying it of the final decision on pended `$submit` requests. Not needed if the
              PAS client created a Subscription with an appropriate header value in the `channel.header` element.
              If a value for the `authorization` header is provided in `channel.header`, this value will override it.
            )

      # Pended responses lead to notifications, which need the PAS client's Subscription
      def check_notification_prerequisites
        return unless pended_responses_provided?

        require_unmodified_subscription(skip_message: MS_PENDED_NO_SUBSCRIPTION_SKIP_MESSAGE,
                                        modified_skip_message: MS_PENDED_MODIFIED_SUBSCRIPTION_SKIP_MESSAGE)
      end

      def notification_description_for_wait
        <<~DESCRIPTION.strip
          ### Notifications

          #{notification_behavior_for_wait}
        DESCRIPTION
      end

      def notification_behavior_for_wait
        unless pended_responses_provided?
          return "None of the responses in the '**#{input_title(:ms_submit_responses)}**' input are pended, so " \
                 'Inferno will not send notifications.'
        end

        source = if ms_submit_notifications.present?
                   "selected from the '**#{input_title(:ms_submit_notifications)}**' input, or mocked if no " \
                     'entry matches'
                 else
                   'mocked from the pended response'
                 end
        "After each pended `$submit` response, Inferno will send a notification with the final decision, #{source}. " \
          'Notifications are not sent once this wait ends, so wait at least 15 seconds after the last pended ' \
          'response before continuing.'
      end

      # Whether any of the tester-provided $submit responses pend the decision. An unusable input is reported
      # when Inferno tries to use it to respond to a request.
      def pended_responses_provided?
        return @pended_responses_provided if defined?(@pended_responses_provided)

        candidates = UserInputResponse.parse_candidates(self, :ms_submit_responses, ms_submit_responses,
                                                        ResponseSelectionUtils::RESPONSE_RESOURCE_TYPES)
        @pended_responses_provided = Array(candidates).any? do |candidate|
          PendedResponseDetection.pended?(as_returned(ResponseSelectionUtils.entity_response(candidate)))
        end
      rescue UserInputResponse::InvalidInputError
        @pended_responses_provided = false
      end

      # Inferno returns a tester-provided response as fhir_models reads it, which drops malformed resources,
      # unless fhir_models can't read it at all - see ResponseGenerator#update_tester_provided_response. A
      # response template is instantiated first, and fhir_models would drop its $forEach objects, so it is
      # checked as written.
      def as_returned(response)
        return response if response.is_a?(Hash) && ResponseTemplate.template?(response.to_json)

        resource = FHIR.from_contents(response.to_json) if response.is_a?(Hash)
        resource.present? ? resource.to_json : response
      end
    end
  end
end
