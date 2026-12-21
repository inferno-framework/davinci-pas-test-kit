require_relative '../cross_suite/pas_constants'

module DaVinciPASTestKit
  class Generator
    class ServerSuiteGenerator
      class << self
        def generate(ig_metadata, base_output_dir)
          new(ig_metadata, base_output_dir).generate
        end
      end

      attr_accessor :ig_metadata, :base_output_dir

      def initialize(ig_metadata, base_output_dir)
        self.ig_metadata = ig_metadata
        self.base_output_dir = base_output_dir
      end

      def template
        @template ||= File.read(File.join(__dir__, 'templates', 'server_suite.rb.erb'))
      end

      def output
        @output ||= ERB.new(template).result(binding)
      end

      def base_output_file_name
        'server_suite.rb'
      end

      def class_name
        'ServerSuite'
      end

      def module_name
        "DaVinciPAS#{ig_metadata.reformatted_version.upcase}"
      end

      def output_file_name
        File.join(base_output_dir, base_output_file_name)
      end

      def suite_id
        "davinci_pas_server_suite_#{ig_metadata.reformatted_version}"
      end

      def title
        "Da Vinci PAS Server Suite #{ig_metadata.ig_version}"
      end

      # The validator_configuration.rb constant listing the IGs for this version, e.g. V221_VALIDATOR_IGS.
      # A version without one fails when the generated suite loads.
      def validator_igs_constant
        "V#{ig_metadata.ig_version.delete('v.')}_VALIDATOR_IGS"
      end

      # v2.2+ suites use the targeted suppression list; v2.0.1 keeps the legacy list plus the
      # targeted entries.
      def suppressed_messages_constant
        PASConstants.pas_v2_2?(ig_metadata.ig_version) ? 'V221_SUPPRESSED_MESSAGES' : 'V201_SUPPRESSED_MESSAGES'
      end

      # Whether the suite validates DTR QuestionnaireResponse Bundles with DTR_QR_BUNDLE_VALIDATOR, as
      # PasBundleValidation does for v2.2 versions.
      def dtr_validator?
        PASConstants.pas_v2_2?(ig_metadata.ig_version)
      end

      def ig_link
        case ig_metadata.ig_version
        when 'v2.0.1'
          'https://hl7.org/fhir/us/davinci-pas/STU2/'
        when 'v2.2.1'
          'https://hl7.org/fhir/us/davinci-pas/2.2.1/'
        else
          'https://hl7.org/fhir/us/davinci-pas/history.html'
        end
      end

      def generate
        File.write(output_file_name, output)
      end

      def groups
        ig_metadata.use_case_groups
      end

      def group_id_list
        @group_id_list ||= groups.map { |group| group[:id] }
          .reject { |id| id.include?('client') }
          .reject { |id| id.include?('must_support') }
      end

      def group_file_list
        @group_file_list ||= groups.map { |group| group[:file_name].delete_suffix('.rb') }
          .reject { |name| name.include?('client') }
      end

      def error_group_file_name
        "../../#{ig_metadata.ig_version}/pas_error_group"
      end

      def error_group_id
        "pas_#{ig_metadata.reformatted_version}_error_group"
      end

      # Claim Updates is a v2.2.x feature (it relies on the PAS Claim Update profile), so it is only
      # wired into the v2.2+ server suites.
      def claim_updates_group?
        ig_metadata.ig_version.start_with?('v2.2')
      end

      def claim_updates_group_file_name
        "../../#{ig_metadata.ig_version}/pas_server_claim_updates_group"
      end

      def claim_updates_group_id
        "pas_server_#{ig_metadata.reformatted_version}_claim_updates"
      end

      # The PAS requirement set renamed its server-side actor from "Server" (v2.0.1) to "PAS Payer"
      # (v2.2.1). The actor must match the requirement source exactly or `verifies_requirements`
      # annotations will not resolve.
      def pas_requirement_set_actor
        ig_metadata.ig_version.start_with?('v2.2') ? 'PAS Payer' : 'Server'
      end

      def must_support_group_id
        @must_support_group_id ||= groups.map { |group| group[:id] }
          .reject { |id| id.include?('client') }
          .find { |id| id.include?('must_support') }
      end
    end
  end
end
