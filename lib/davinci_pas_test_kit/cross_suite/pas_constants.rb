module DaVinciPASTestKit
  module PASConstants
    CLAIM_PROFILE = 'http://hl7.org/fhir/us/davinci-pas/StructureDefinition/profile-claim-update'.freeze
    CLAIM_PROFILE_FIRST_SUBMIT = 'http://hl7.org/fhir/us/davinci-pas/StructureDefinition/profile-claim'.freeze
    CLAIM_RESPONSE_PROFILE = 'http://hl7.org/fhir/us/davinci-pas/StructureDefinition/profile-claimresponse'.freeze
    CLAIM_INQUIRY_PROFILE = 'http://hl7.org/fhir/us/davinci-pas/StructureDefinition/profile-claim-inquiry'.freeze
    CLAIM_INQUIRY_RESPONSE_PROFILE = 'http://hl7.org/fhir/us/davinci-pas/StructureDefinition/profile-claiminquiryresponse'.freeze
    DATA_ABSENT_REASON_EXTENSION_URL = 'http://hl7.org/fhir/StructureDefinition/data-absent-reason'.freeze
    # The PAS Claim profile's note says the Bundle option of the AdditionalInformation supportingInfo slice
    # is meant to be DTR's QuestionnaireResponse Bundle. The v2.2 suites validate it against DTR 2.2.0.
    ADDITIONAL_INFORMATION_CATEGORY_SYSTEM = 'http://hl7.org/fhir/us/davinci-pas/CodeSystem/PASTempCodes'.freeze
    ADDITIONAL_INFORMATION_CATEGORY_CODE = 'additionalInformation'.freeze
    DTR_QR_BUNDLE_PROFILE_V2_2 = 'http://hl7.org/fhir/us/davinci-dtr/StructureDefinition/DTR-QRBundle|2.2.0'.freeze

    # US Core versions that PAS v2.2 lets supporting information resources conform to
    US_CORE_VERSION_3_1_1 = '3.1.1'.freeze
    US_CORE_VERSION_6_1_0 = '6.1.0'.freeze
    US_CORE_VERSION_7_0_0 = '7.0.0'.freeze
    # Validated against by suites that do not offer the US Core Version option (the v2.2 server suite)
    DEFAULT_US_CORE_VERSION = US_CORE_VERSION_6_1_0

    BUNDLE_PROFILES_FOR_OPERATION_TYPE = {
      submit_request: 'http://hl7.org/fhir/us/davinci-pas/StructureDefinition/profile-pas-request-bundle',
      submit_response: 'http://hl7.org/fhir/us/davinci-pas/StructureDefinition/profile-pas-response-bundle',
      inquire_request: 'http://hl7.org/fhir/us/davinci-pas/StructureDefinition/profile-pas-inquiry-request-bundle',
      inquire_response: 'http://hl7.org/fhir/us/davinci-pas/StructureDefinition/profile-pas-inquiry-response-bundle'
    }.freeze

    REFERENCE_NUMBER_EXTENSIONS = {
      authorization_number: 'http://hl7.org/fhir/us/davinci-pas/StructureDefinition/extension-authorizationNumber',
      administration_reference_number: 'http://hl7.org/fhir/us/davinci-pas/StructureDefinition/extension-administrationReferenceNumber'
    }.freeze

    # Whether an IG version ('v2.2.1' or '2.2.1') is a PAS v2.2 version.
    def self.pas_v2_2?(version)
      version.to_s.delete_prefix('v').match?(/\A2\.2(\.|\z)/)
    end

    def self.bundle_profile_url_for_operation_and_type(operation, type)
      BUNDLE_PROFILES_FOR_OPERATION_TYPE[:"#{operation}_#{type}"]
    end

    def self.bundle_profile_name_for_operation_and_type(operation, type)
      url = bundle_profile_url_for_operation_and_type(operation, type)
      url.split('/profile-').last.titleize.gsub('Pas', 'PAS')
    end

    X12_ADJUDICATION_CODES = {
      approval: 'A1',
      denial: 'A3',
      pended: 'A4',
      modification: 'A6'
    }.freeze

    # Carry an X12 adjudication code on each ClaimResponse item adjudication
    REVIEW_ACTION_EXTENSION_URL = 'http://hl7.org/fhir/us/davinci-pas/StructureDefinition/extension-reviewAction'.freeze
    REVIEW_ACTION_CODE_EXTENSION_URL =
      'http://hl7.org/fhir/us/davinci-pas/StructureDefinition/extension-reviewActionCode'.freeze
  end
end
