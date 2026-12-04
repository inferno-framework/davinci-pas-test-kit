RSpec.describe DaVinciPASTestKit do
  let(:x12_value_set_not_found) do
    'Claim/ReferralAuthorizationExample: Claim.extension[0].value.ofType(CodeableConcept): ' \
      "ValueSet 'https://valueset.x12.org/x217/005010/request/2000E/UM/1/06/00/1338' not found " \
      '(validating against http://hl7.org/fhir/us/davinci-pas/StructureDefinition/profile-claim|2.2.1 [PASClaim])'
  end

  let(:x12_code_system_not_found) do
    'Organization/UMOExample: Organization.type[0].coding[0]: ' \
      "A definition for CodeSystem 'https://codesystem.x12.org/005010/98' could not be found, " \
      'so the code cannot be validated ' \
      '(validating against http://hl7.org/fhir/us/davinci-pas/StructureDefinition/profile-requestor|2.2.1 ' \
      '[PASRequestor])'
  end

  # Some X12 codes are referenced with a valueset.x12.org URL as their code system.
  let(:x12_code_system_not_found_valueset_url) do
    'ClaimResponse/ReferralAuthorizationResponseExample: ' \
      'ClaimResponse.addItem[0].extension[6].value.ofType(CodeableConcept).coding[0].system: ' \
      "A definition for CodeSystem 'https://valueset.x12.org/x217/005010/response/2000F/NX1/1/01/00/1345' " \
      'could not be found, so the code cannot be validated'
  end

  # NUBC revenue codes are proprietary; the example data references the code system under both URLs.
  let(:nubc_code_system_not_found) do
    'Claim/ReferralAuthorizationExample: Claim.item[0].revenue.coding[0]: ' \
      "A definition for CodeSystem 'https://www.nubc.org/revenue-code' could not be found, " \
      'so the code cannot be validated'
  end

  let(:nubc_code_system_not_found_alt_url) do
    'Claim/ReferralAuthorizationExample: Claim.item[0].revenue.coding[0]: ' \
      "A definition for CodeSystem 'https://www.nubc.org/CodeSystem/RevenueCodes' could not be found, " \
      'so the code cannot be validated'
  end

  # Extension-placement errors carry the element context in the message as "(this element is [...])".
  # Each fixture below uses the exact context the IG defect forces.
  let(:authorization_number_at_claim) do
    'Claim/ReferralAuthorizationExample: Claim.extension[0]: ' \
      'The extension http://hl7.org/fhir/us/davinci-pas/StructureDefinition/extension-authorizationNumber v2.2.1 ' \
      'is not allowed to be used at this point (this element is [Claim]; ' \
      'allowed for this version = e:Claim.item, e:ClaimResponse.item)'
  end

  let(:info_changed_at_supporting_info) do
    'Claim/ReferralAuthorizationExample: Claim.supportingInfo[2]: ' \
      'The extension http://hl7.org/fhir/us/davinci-pas/StructureDefinition/extension-infoChanged v2.2.1 ' \
      'is not allowed to be used at this point (this element is [BackboneElement, Claim.supportingInfo]; ' \
      'allowed for this version = e:Claim.item)'
  end

  let(:info_cancelled_at_supporting_info) do
    'Claim/ReferralAuthorizationExample: Claim.supportingInfo[2]: ' \
      'The modifier extension http://hl7.org/fhir/us/davinci-pas/StructureDefinition/' \
      'modifierextension-infoCancelled v2.2.1 is not allowed to be used at this point ' \
      '(this element is [BackboneElement, Claim.supportingInfo]; allowed = e:Claim.item)'
  end

  let(:certification_type_at_add_item) do
    'ClaimResponse/ReferralAuthorizationResponseExample: ClaimResponse.addItem[0]: ' \
      'The extension http://hl7.org/fhir/us/davinci-pas/StructureDefinition/extension-certificationType v2.2.1 ' \
      'is not allowed to be used at this point (this element is [BackboneElement, ClaimResponse.addItem]; ' \
      'allowed for this version = e:Claim, e:Claim.item)'
  end

  let(:product_or_service_code_end_at_service_request) do
    'ServiceRequest/ReferralRequestExample: ServiceRequest.extension[0]: ' \
      'The extension http://hl7.org/fhir/us/davinci-pas/StructureDefinition/extension-productOrServiceCodeEnd v2.2.1 ' \
      'is not allowed to be used at this point (this element is [ServiceRequest]; ' \
      'allowed for this version = e:Claim.item, e:ClaimResponse)'
  end

  let(:product_or_service_code_end_at_add_item) do
    'ClaimResponse/ReferralAuthorizationResponseExample: ClaimResponse.addItem[0]: ' \
      'The extension http://hl7.org/fhir/us/davinci-pas/StructureDefinition/extension-productOrServiceCodeEnd v2.2.1 ' \
      'is not allowed to be used at this point (this element is [BackboneElement, ClaimResponse.addItem]; ' \
      'allowed for this version = e:Claim.item, e:ClaimResponse)'
  end

  # Same extensions, but at a genuinely wrong location: these must NOT be suppressed.
  let(:authorization_number_at_wrong_location) do
    'Patient/SubscriberExample: Patient.extension[0]: ' \
      'The extension http://hl7.org/fhir/us/davinci-pas/StructureDefinition/extension-authorizationNumber v2.2.1 ' \
      'is not allowed to be used at this point (this element is [Patient]; ' \
      'allowed for this version = e:Claim.item)'
  end

  let(:info_changed_at_wrong_location) do
    'Claim/ReferralAuthorizationExample: Claim.extension[0]: ' \
      'The extension http://hl7.org/fhir/us/davinci-pas/StructureDefinition/extension-infoChanged v2.2.1 ' \
      'is not allowed to be used at this point (this element is [Claim]; allowed for this version = e:Claim.item)'
  end

  let(:certification_type_at_wrong_location) do
    'Claim/ReferralAuthorizationExample: Claim.item[0]: ' \
      'The extension http://hl7.org/fhir/us/davinci-pas/StructureDefinition/extension-certificationType v2.2.1 ' \
      'is not allowed to be used at this point (this element is [BackboneElement, Claim.item]; allowed = e:Claim)'
  end

  let(:non_x12_value_set_not_found) do
    'Patient/SubscriberExample: Patient.communication[0].language: ' \
      "ValueSet 'http://hl7.org/fhir/us/core/ValueSet/simple-language' not found"
  end

  let(:x12_value_set_membership_failure) do
    'Claim/ReferralAuthorizationExample: Claim.item[0].category: ' \
      'None of the codings provided are in the value set ' \
      "'https://valueset.x12.org/x217/005010/request/2000F/UM/1/03/00/1365', " \
      'and a coding from this value set is required'
  end

  # NUBC revenue codes are must-support (not required), so the element is empty in the IG examples
  # but populated by the must support tests; the value set cannot be expanded, so the membership
  # check is unactionable and is suppressed.
  let(:nubc_value_set_membership_failure) do
    'Claim/ReferralAuthorizationExample: Claim.item[0].revenue: ' \
      "None of the codings provided are in the value set 'AHA NUBC Revenue Value Set' " \
      '(http://hl7.org/fhir/us/davinci-pas/ValueSet/AHANUBCRevenueCodes|2.2.1), and a coding from this value set ' \
      'is required'
  end

  # Other PAS-defined value sets whose members are entirely X12 codes; membership is unactionable.
  let(:pwk01_value_set_membership_failure) do
    'DocumentReference/DocumentReferenceExample: DocumentReference.type: ' \
      "None of the codings provided are in the value set 'PAS PWK01 Attachment Report Type Code Value Set' " \
      '(http://hl7.org/fhir/us/davinci-pas/ValueSet/pas-pwk01-attachment-report-type-code|2.2.1), and a coding ' \
      'should come from this value set'
  end

  let(:communication_medium_value_set_membership_failure) do
    'CommunicationRequest/CommunicationRequestExample: CommunicationRequest.medium[0]: ' \
      "None of the codings provided are in the value set 'PAS Communication Medium Value Set' " \
      '(http://hl7.org/fhir/us/davinci-pas/ValueSet/PASCommunicationRequestMedium|2.2.1), and a coding from this ' \
      'value set is required'
  end

  let(:details_for_matching_profile) do
    'Bundle/ReferralAuthorizationBundleExample: Bundle.entry[0]: ' \
      'Details for Claim/ReferralAuthorizationExample matching against profile ' \
      'http://hl7.org/fhir/us/davinci-pas/StructureDefinition/profile-claim|2.2.1'
  end

  let(:hcpcs_code_system_not_found) do
    'Claim/ReferralAuthorizationExample: Claim.item[0].productOrService.coding[0]: ' \
      "A definition for CodeSystem 'http://www.cms.gov/Medicare/Coding/HCPCSReleaseCodeSets' " \
      'could not be found, so the code cannot be validated'
  end

  let(:profile_match_error) do
    'Bundle/ReferralAuthorizationBundleExample: Bundle.entry[3]: ' \
      'Unable to find a profile match for Coverage/InsuranceExample among choices: ' \
      'http://hl7.org/fhir/us/davinci-pas/StructureDefinition/profile-coverage|2.2.1'
  end

  let(:all_ok_message) do
    'Bundle.entry[0].resource.ofType(Claim): All OK'
  end

  let(:coverage_information_codes) { 'http://hl7.org/fhir/us/davinci-crd/CodeSystem/coverage-information-codes' }
  let(:crd_temp_code_system) { 'http://hl7.org/fhir/us/davinci-crd/CodeSystem/temp' }

  # Where the validator reports a message on a QuestionnaireResponse in a PAS request: in a DTR
  # QuestionnaireResponse Bundle, as DTR requires (the default), or directly in the request Bundle, which the
  # PAS 2.2.1 Claim profile also allows. The location is stripped before matching, so both must match.
  def qr_location(path, wrapped: true)
    if wrapped
      "Bundle/dtr-qr-bundle: Bundle.entry[0].resource/*QuestionnaireResponse/dtr-qr*/#{path}: "
    else
      "QuestionnaireResponse/dtr-qr: QuestionnaireResponse#{path}: "
    end
  end

  # The DTR intendedUse binding error (see V221_PACKAGE_CONFLICT_SUPPRESSIONS), with the given DocReason
  # version and codes.
  def doc_reason_binding_error(codes, doc_reason_version: '2.1.0', wrapped: true)
    qr_location('.extension[0].value.ofType(CodeableConcept)', wrapped:) +
      "None of the codings provided are in the value set 'CRD Coverage Information Documentation Reason Value Set' " \
      "(http://hl7.org/fhir/us/davinci-crd/ValueSet/DocReason|#{doc_reason_version}), and a coding from this " \
      "value set is required) (codes = #{codes})"
  end

  # Messages from a DTR 2.2.0 QuestionnaireResponse checked against DTR 2.1.0 and CRD 2.1.0 definitions
  # (see V221_PACKAGE_CONFLICT_SUPPRESSIONS), as the HL7 validator reported them in the v2.2.1 client suite.
  def crd_binding_error(code, value_set, version: '2.1.0', wrapped: true)
    value_set_url = "http://hl7.org/fhir/us/davinci-crd/ValueSet/#{value_set}|#{version}"
    qr_location('.extension[3].extension[1].value.ofType(code)', wrapped:) +
      "The value provided ('#{code}') was not found in the value set 'CRD Value Set' (#{value_set_url}), " \
      "and a code is required from this value set  (error message = The provided code '#{crd_temp_code_system}" \
      "##{code}' was not found in the value set '#{value_set_url}'; Unknown code '#{code}' in the CodeSystem " \
      "'#{crd_temp_code_system}' version '2.2.1')"
  end

  def crd_system_not_determined(code, value_set, version: '2.1.0', wrapped: true)
    qr_location('.extension[3].extension[3].value.ofType(code)', wrapped:) +
      "The System URI could not be determined for the code '#{code}' in the ValueSet " \
      "'http://hl7.org/fhir/us/davinci-crd/ValueSet/#{value_set}|#{version}'"
  end

  def crd_temp_unknown_code(code, version: '2.2.1', wrapped: true)
    qr_location('.extension[3].extension[1].value.ofType(code).code', wrapped:) +
      "Unknown code '#{code}' in the CodeSystem '#{crd_temp_code_system}' version '#{version}'"
  end

  # The same CodeSystem/temp lookup on an intendedUse coding, as the HL7 validator reported it for an intendedUse
  # with only CodeSystem/temp withpa (coding 0), or with coverage-information-codes withpa and then
  # CodeSystem/temp withpa (coding 1). No DocReason binding error is reported for either.
  def intended_use_temp_unknown_code(code, coding: 0, wrapped: true)
    qr_location(".extension[0].value.ofType(CodeableConcept).coding[#{coding}].code", wrapped:) +
      "Unknown code '#{code}' in the CodeSystem '#{crd_temp_code_system}' version '2.2.1'"
  end

  def qr_context_slice_error(found, profile_version: '2.1.0', minimum: 2, wrapped: true)
    qr_location('', wrapped:) +
      "Slice 'QuestionnaireResponse.extension:context' for extension " \
      "'http://hl7.org/fhir/us/davinci-dtr/StructureDefinition/qr-context': minimum required = #{minimum}, " \
      "but only found #{found} (from http://hl7.org/fhir/us/davinci-dtr/StructureDefinition/" \
      "dtr-questionnaireresponse|#{profile_version})"
  end

  def information_origin_binding_warning(code, version: '2.1.0', wrapped: true)
    value_set_url = "http://hl7.org/fhir/us/davinci-dtr/ValueSet/informationOrigins|#{version}"
    qr_location('.item[0].answer[0].extension[0].extension[0].value.ofType(code)', wrapped:) +
      "The value provided ('#{code}') was not found in the value set 'Information Origins Value Set' " \
      "(#{value_set_url}), and a code should come from this value set unless it has no suitable code " \
      '(note that the validator cannot judge what is suitable)'
  end

  def information_origin_invariant_error(key: 'dtrx-1', wrapped: true)
    qr_location('.item[0].answer[0].extension[0]', wrapped:) +
      "Constraint failed: #{key}: 'If source is 'override' or 'manual' then an author SHALL be supplied, " \
      "otherwise author is prohibited.' (defined in " \
      'http://hl7.org/fhir/us/davinci-dtr/StructureDefinition/information-origin)'
  end

  def validator_message(text, type)
    Inferno::Entities::Message.new(type:, message: text)
  end

  [
    [DaVinciPASTestKit::DaVinciPASV221::ServerSuite, :default],
    [DaVinciPASTestKit::DaVinciPASV221::ClientSuite, :default],
    # Must suppress the same messages as the default validator, so tester-provided responses
    # aren't held to a stricter standard than requests for anything but custom extensions.
    [DaVinciPASTestKit::DaVinciPASV221::ClientSuite, DaVinciPASTestKit::NO_CUSTOM_EXTENSIONS_VALIDATOR]
  ].each do |suite, validator_name|
    describe "#{suite.title} #{validator_name} validator message exclusions" do
      let(:exclude_message) { suite.fhir_validators[validator_name].first.exclude_message }

      it 'excludes unresolvable X12 value set messages at every severity' do
        %w[error warning info].each do |type|
          expect(exclude_message.call(validator_message(x12_value_set_not_found, type))).to be true
        end
      end

      it 'excludes unresolvable X12 code system messages under either x12.org subdomain' do
        expect(exclude_message.call(validator_message(x12_code_system_not_found, 'warning'))).to be true
        expect(exclude_message.call(validator_message(x12_code_system_not_found_valueset_url, 'warning'))).to be true
      end

      it 'excludes unresolvable NUBC revenue code system messages under either code system URL' do
        expect(exclude_message.call(validator_message(nubc_code_system_not_found, 'warning'))).to be true
        expect(exclude_message.call(validator_message(nubc_code_system_not_found_alt_url, 'warning'))).to be true
      end

      it 'excludes IG-defect extension placement errors at the specific forced location' do
        expect(exclude_message.call(validator_message(authorization_number_at_claim, 'error'))).to be true
        expect(exclude_message.call(validator_message(info_changed_at_supporting_info, 'error'))).to be true
        expect(exclude_message.call(validator_message(info_cancelled_at_supporting_info, 'error'))).to be true
        expect(exclude_message.call(validator_message(certification_type_at_add_item, 'error'))).to be true
      end

      it 'excludes productOrServiceCodeEnd at both forced locations (ServiceRequest and addItem)' do
        expect(exclude_message.call(validator_message(product_or_service_code_end_at_service_request, 'error')))
          .to be true
        expect(exclude_message.call(validator_message(product_or_service_code_end_at_add_item, 'error'))).to be true
      end

      it 'excludes code membership failures against the unexpandable NUBC revenue value set' do
        expect(exclude_message.call(validator_message(nubc_value_set_membership_failure, 'error'))).to be true
      end

      it 'excludes code membership failures against all-X12 PAS-defined value sets' do
        expect(exclude_message.call(validator_message(pwk01_value_set_membership_failure, 'warning'))).to be true
        expect(exclude_message.call(validator_message(communication_medium_value_set_membership_failure, 'error')))
          .to be true
      end

      it 'does not exclude the same extensions when used at a genuinely wrong location' do
        expect(exclude_message.call(validator_message(authorization_number_at_wrong_location, 'error'))).to be false
        expect(exclude_message.call(validator_message(info_changed_at_wrong_location, 'error'))).to be false
        expect(exclude_message.call(validator_message(certification_type_at_wrong_location, 'error'))).to be false
      end

      it 'does not exclude resolution failures for non-X12 value sets' do
        expect(exclude_message.call(validator_message(non_x12_value_set_not_found, 'warning'))).to be false
      end

      it 'does not exclude code membership failures against X12 value sets' do
        expect(exclude_message.call(validator_message(x12_value_set_membership_failure, 'error'))).to be false
      end

      it 'does not exclude informational profile-slice-matching messages' do
        expect(exclude_message.call(validator_message(details_for_matching_profile, 'info'))).to be false
      end

      it 'does not exclude legacy-only patterns dropped from the targeted list' do
        expect(exclude_message.call(validator_message(hcpcs_code_system_not_found, 'warning'))).to be false
        expect(exclude_message.call(validator_message(profile_match_error, 'error'))).to be false
        expect(exclude_message.call(validator_message(all_ok_message, 'info'))).to be false
      end

      it 'excludes DocReason 2.1.0 binding errors for a CRD 2.2.1 DocReason code' do
        %w[withpa withclaim withorder retain-doc].each do |code|
          message = doc_reason_binding_error("#{coverage_information_codes}##{code}")
          expect(exclude_message.call(validator_message(message, 'error'))).to be true
        end
      end

      it 'excludes DocReason 2.1.0 binding errors when another coding accompanies the CRD 2.2.1 code' do
        message = doc_reason_binding_error(
          "http://hl7.org/fhir/us/davinci-crd/CodeSystem/temp#withpa, #{coverage_information_codes}#withpa"
        )
        expect(exclude_message.call(validator_message(message, 'error'))).to be true
      end

      it 'does not exclude DocReason 2.1.0 binding errors for a coverage-information-codes code outside DocReason' do
        message = doc_reason_binding_error("#{coverage_information_codes}#covered")
        expect(exclude_message.call(validator_message(message, 'error'))).to be false
      end

      it 'does not exclude DocReason 2.1.0 binding errors for a code that only starts with a DocReason code' do
        message = doc_reason_binding_error("#{coverage_information_codes}#withpa-extra")
        expect(exclude_message.call(validator_message(message, 'error'))).to be false
      end

      it 'does not exclude DocReason 2.1.0 binding errors for a CRD 2.1.0 CodeSystem/temp code' do
        message = doc_reason_binding_error('http://hl7.org/fhir/us/davinci-crd/CodeSystem/temp#withpa')
        expect(exclude_message.call(validator_message(message, 'error'))).to be false
      end

      it 'does not exclude DocReason 2.1.0 binding errors for a code from an unrelated code system' do
        message = doc_reason_binding_error('http://example.org/codes#withpa')
        expect(exclude_message.call(validator_message(message, 'error'))).to be false
      end

      it 'does not exclude binding errors against DocReason 2.2.1' do
        message = doc_reason_binding_error("#{coverage_information_codes}#withpa", doc_reason_version: '2.2.1')
        expect(exclude_message.call(validator_message(message, 'error'))).to be false
      end

      it 'does not exclude binding errors against DocReason 2.0.0' do
        message = doc_reason_binding_error("#{coverage_information_codes}#withpa", doc_reason_version: '2.0.0')
        expect(exclude_message.call(validator_message(message, 'error'))).to be false
      end

      it 'excludes CRD 2.1.0 coverage-information binding errors for each code of the CRD 2.2.1 value set' do
        DaVinciPASTestKit::CRD_221_CODES_BY_CRD_210_VALUE_SET.each do |value_set, codes|
          codes.each do |code|
            expect(exclude_message.call(validator_message(crd_binding_error(code, value_set), 'error'))).to be true
            expect(exclude_message.call(validator_message(crd_system_not_determined(code, value_set), 'error')))
              .to be true
            expect(exclude_message.call(validator_message(crd_temp_unknown_code(code), 'error'))).to be true
          end
        end
      end

      it 'does not exclude CRD 2.1.0 coverage-information binding errors for a code from another value set' do
        expect(exclude_message.call(validator_message(crd_binding_error('withpa', 'coverageInfo'), 'error')))
          .to be false
        expect(exclude_message.call(validator_message(crd_system_not_determined('detail-code', 'coverageInfo'),
                                                      'error'))).to be false
      end

      it 'does not exclude CRD coverage-information binding errors for a code not in CRD 2.2.1' do
        expect(exclude_message.call(validator_message(crd_binding_error('unknown', 'coverageInfo'), 'error')))
          .to be false
        expect(exclude_message.call(validator_message(crd_system_not_determined('covered-extra', 'coverageInfo'),
                                                      'error'))).to be false
        expect(exclude_message.call(validator_message(crd_temp_unknown_code('unknown'), 'error'))).to be false
      end

      it 'does not exclude CRD coverage-information binding errors against another value set version' do
        expect(exclude_message.call(validator_message(crd_binding_error('covered', 'coverageInfo', version: '2.2.1'),
                                                      'error'))).to be false
        expect(exclude_message.call(validator_message(
                                      crd_system_not_determined('indeterminate', 'coverageInfo', version: '2.2.1'),
                                      'error'
                                    ))).to be false
        expect(exclude_message.call(validator_message(crd_temp_unknown_code('covered', version: '2.1.0'), 'error')))
          .to be false
      end

      # The CodeSystem/temp lookup doesn't name the value set, so it is suppressed for a code from any of them;
      # a code in the wrong sub-extension is still reported through its binding error.
      it 'excludes the CodeSystem/temp lookup for a CRD 2.2.1 code used in the wrong sub-extension' do
        expect(exclude_message.call(validator_message(crd_temp_unknown_code('withpa'), 'error'))).to be true
      end

      it 'does not exclude the binding error for a CRD 2.2.1 code used in the wrong sub-extension' do
        expect(exclude_message.call(validator_message(crd_binding_error('withpa', 'coverageInfo'), 'error')))
          .to be false
      end

      it 'does not exclude the CodeSystem/temp lookup for a code-typed value outside an extension' do
        message = qr_location('.item[0].answer[0].value.ofType(code).code') +
                  "Unknown code 'covered' in the CodeSystem '#{crd_temp_code_system}' version '2.2.1'"
        expect(exclude_message.call(validator_message(message, 'error'))).to be false
      end

      {
        'the only intendedUse coding, in a DTR QuestionnaireResponse Bundle' => { coding: 0, wrapped: true },
        'the second intendedUse coding, in a DTR QuestionnaireResponse Bundle' => { coding: 1, wrapped: true },
        'the only intendedUse coding, directly in the request Bundle' => { coding: 0, wrapped: false },
        'the second intendedUse coding, directly in the request Bundle' => { coding: 1, wrapped: false }
      }.each do |description, options|
        it "does not exclude the CodeSystem/temp lookup for #{description}" do
          DaVinciPASTestKit::CRD_221_CODES_BY_CRD_210_VALUE_SET['DocReason'].each do |code|
            message = intended_use_temp_unknown_code(code, **options)
            expect(exclude_message.call(validator_message(message, 'error'))).to be false
          end
        end
      end

      it 'excludes the CRD 2.1.0 coverage-information messages when the validator adds a profile suffix' do
        suffix = ' (validating against http://hl7.org/fhir/us/davinci-dtr/StructureDefinition/' \
                 'dtr-questionnaireresponse|2.1.0 [DTRQuestionnaireResponse])'
        [
          crd_system_not_determined('indeterminate', 'AdditionalDocumentation'),
          crd_temp_unknown_code('conditional')
        ].each do |message|
          expect(exclude_message.call(validator_message(message + suffix, 'error'))).to be true
        end
      end

      it 'excludes the DTR 2.1.0 qr-context minimum for fewer than two contexts' do
        expect(exclude_message.call(validator_message(qr_context_slice_error(1), 'error'))).to be true
        expect(exclude_message.call(validator_message(qr_context_slice_error(0), 'error'))).to be true
      end

      it 'does not exclude qr-context cardinality errors from another profile version or minimum' do
        expect(exclude_message.call(validator_message(qr_context_slice_error(1, profile_version: '2.2.0'), 'error')))
          .to be false
        expect(exclude_message.call(validator_message(qr_context_slice_error(2, minimum: 3), 'error'))).to be false
      end

      it 'excludes DTR 2.1.0 information-origin binding warnings for the DTR 2.2.0 automatic source codes' do
        %w[auto-client auto-server].each do |code|
          expect(exclude_message.call(validator_message(information_origin_binding_warning(code), 'warning')))
            .to be true
        end
      end

      it 'does not exclude information-origin binding warnings for other codes or versions' do
        other_version = information_origin_binding_warning('auto-client', version: '2.2.0')
        expect(exclude_message.call(validator_message(information_origin_binding_warning('automatic'), 'warning')))
          .to be false
        expect(exclude_message.call(validator_message(other_version, 'warning'))).to be false
      end

      it 'excludes the DTR 2.1.0 information-origin dtrx-1 invariant error' do
        expect(exclude_message.call(validator_message(information_origin_invariant_error, 'error'))).to be true
      end

      it 'excludes the conflict messages for a QuestionnaireResponse outside a DTR QuestionnaireResponse Bundle' do
        [
          doc_reason_binding_error("#{coverage_information_codes}#withpa", wrapped: false),
          crd_binding_error('covered', 'coverageInfo', wrapped: false),
          crd_system_not_determined('indeterminate', 'coverageInfo', wrapped: false),
          crd_temp_unknown_code('covered', wrapped: false),
          qr_context_slice_error(1, wrapped: false),
          information_origin_binding_warning('auto-client', wrapped: false),
          information_origin_invariant_error(wrapped: false)
        ].each do |message|
          expect(exclude_message.call(validator_message(message, 'error'))).to be true
        end
      end

      it 'does not exclude other information-origin invariant errors' do
        expect(exclude_message.call(validator_message(information_origin_invariant_error(key: 'dtrx-2'), 'error')))
          .to be false
      end
    end
  end

  [
    [DaVinciPASTestKit::DaVinciPASV201::ServerSuite, :default],
    [DaVinciPASTestKit::DaVinciPASV201::ClientSuite, :default],
    # Must suppress the same messages as the default validator, so tester-provided responses
    # aren't held to a stricter standard than requests for anything but custom extensions.
    [DaVinciPASTestKit::DaVinciPASV201::ClientSuite, DaVinciPASTestKit::NO_CUSTOM_EXTENSIONS_VALIDATOR]
  ].each do |suite, validator_name|
    describe "#{suite.title} #{validator_name} validator message exclusions" do
      let(:exclude_message) { suite.fhir_validators[validator_name].first.exclude_message }

      it 'excludes the targeted X12 patterns at every severity' do
        %w[error warning info].each do |type|
          expect(exclude_message.call(validator_message(x12_value_set_not_found, type))).to be true
        end
        expect(exclude_message.call(validator_message(x12_code_system_not_found, 'warning'))).to be true
        expect(exclude_message.call(validator_message(x12_code_system_not_found_valueset_url, 'warning'))).to be true
      end

      it 'still excludes legacy suppression patterns' do
        expect(exclude_message.call(validator_message(hcpcs_code_system_not_found, 'warning'))).to be true
        expect(exclude_message.call(validator_message(profile_match_error, 'error'))).to be true
        expect(exclude_message.call(validator_message(all_ok_message, 'info'))).to be true
      end

      # The v2.0.1 list keeps the original location-blind extension suppressions, so it still
      # excludes these placement errors regardless of where the extension was seen. The location
      # anchoring only applies to the v2.2.1 list.
      it 'excludes extension placement errors regardless of location' do
        expect(exclude_message.call(validator_message(authorization_number_at_claim, 'error'))).to be true
        expect(exclude_message.call(validator_message(authorization_number_at_wrong_location, 'error'))).to be true
      end

      it 'does not exclude resolution failures for non-X12 value sets' do
        expect(exclude_message.call(validator_message(non_x12_value_set_not_found, 'warning'))).to be false
      end

      # The CRD and DTR package conflict comes from the PAS 2.2.1 package dependencies only.
      it 'does not exclude DocReason 2.1.0 binding errors' do
        message = doc_reason_binding_error("#{coverage_information_codes}#withpa")
        expect(exclude_message.call(validator_message(message, 'error'))).to be false
      end

      it 'does not exclude the other DTR 2.1.0 and CRD 2.1.0 conflict messages' do
        [
          crd_binding_error('covered', 'coverageInfo'),
          crd_system_not_determined('indeterminate', 'coverageInfo'),
          crd_temp_unknown_code('covered'),
          qr_context_slice_error(1),
          information_origin_binding_warning('auto-client'),
          information_origin_invariant_error
        ].each do |message|
          expect(exclude_message.call(validator_message(message, 'error'))).to be false
        end
      end
    end
  end
end
