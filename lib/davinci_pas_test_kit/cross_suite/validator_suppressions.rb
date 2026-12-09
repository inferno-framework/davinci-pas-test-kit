module DaVinciPASTestKit
  # Validator message suppressions, split by suite version:
  #
  # * V221_SUPPRESSIONS is the targeted list used by the v2.2.1 suites. Each entry is anchored to a
  #   specific unactionable failure mode confirmed to still occur in current validator output
  #   (HL7 validator 6.9.x) for v2.2.1 profiles, IG examples, and test kit payloads.
  # * V221_PACKAGE_CONFLICT_SUPPRESSIONS and V221_LOCATED_PACKAGE_CONFLICT_SUPPRESSIONS cover failures
  #   that come from the v2.2.1 IG's package dependencies, so they apply to the v2.2.1 suites only.
  # * LEGACY_SUPPRESSIONS is the previous list, retained unchanged for the v2.0.1 suites.
  #
  # The suites call v221_suppressed_message? or v201_suppressed_message? (end of this file).
  #
  # rubocop:disable Layout/LineLength
  V221_SUPPRESSIONS = [
    # X12 value set and code system definitions are proprietary and not available to the validator,
    # so resolution failures for them are not actionable by users. The IG references X12 URLs under
    # both x12.org subdomains, and uses valueset.x12.org URLs as code system URLs in some places, so
    # both patterns accept either subdomain.
    %r{ValueSet 'https://(?:valueset|codesystem)\.x12\.org/[^']+' not found},
    %r{A definition for CodeSystem 'https://(?:codesystem|valueset)\.x12\.org/[^']+' could not be found, so the code cannot be validated},
    # The NUBC revenue code system is proprietary as well and cannot be resolved. The test kit's
    # example data references it under both of the URLs the IG has used for it.
    %r{A definition for CodeSystem 'https://www\.nubc\.org/(revenue-code|CodeSystem/RevenueCodes)' could not be found, so the code cannot be validated},
    # Because that code system is unavailable, membership in the PAS-defined value set built on it
    # cannot be checked either. Claim.item.revenue is must-support (not required), so the IG examples
    # leave it empty and the IG QA never hits this, but the must support tests populate it, so the
    # code cannot be checked against the value set and the error is unactionable.
    "None of the codings provided are in the value set 'AHA NUBC Revenue Value Set' (http://hl7.org/fhir/us/davinci-pas/ValueSet/AHANUBCRevenueCodes",
    # These PAS-defined value sets draw all their members from X12 code systems, so membership
    # cannot be checked and the failure is unactionable. Anchored on each value set's canonical URL.
    %r{None of the codings provided are in the value set .*http://hl7\.org/fhir/us/davinci-pas/ValueSet/pas-pwk01-attachment-report-type-code},
    %r{None of the codings provided are in the value set .*http://hl7\.org/fhir/us/davinci-pas/ValueSet/PASCommunicationRequestMedium},
    # The IG references this draft code system with bindings stronger than example.
    'Reference to draft CodeSystem http://hl7.org/fhir/us/davinci-pas/CodeSystem/PASTempCodes',
    # IG defect: these extensions are marked must-support at a location that their own context
    # definition does not permit, so the validator rejects them where the profile requires them.
    # Each pattern is anchored to the specific element context that the IG forces (reported by the
    # validator as "(this element is [...])"), so a genuinely misplaced extension is not suppressed.
    # extension-authorizationNumber/administrationReferenceNumber: context allows Claim.item only,
    # but profile-claim-base marks them must-support on Claim.extension.
    %r{The extension http://hl7\.org/fhir/us/davinci-pas/StructureDefinition/extension-authorizationNumber( v[\d.]+)? is not allowed to be used at this point \(this element is \[Claim\]},
    %r{The extension http://hl7\.org/fhir/us/davinci-pas/StructureDefinition/extension-administrationReferenceNumber( v[\d.]+)? is not allowed to be used at this point \(this element is \[Claim\]},
    # extension-infoChanged/modifierextension-infoCancelled: context lists Claim.item only, but
    # profile-claim-base marks them must-support on Claim.supportingInfo as well.
    %r{The extension http://hl7\.org/fhir/us/davinci-pas/StructureDefinition/extension-infoChanged( v[\d.]+)? is not allowed to be used at this point \(this element is \[(?:BackboneElement, )?Claim\.supportingInfo\]},
    %r{The modifier extension http://hl7\.org/fhir/us/davinci-pas/StructureDefinition/modifierextension-infoCancelled( v[\d.]+)? is not allowed to be used at this point \(this element is \[(?:BackboneElement, )?Claim\.supportingInfo\]},
    # extension-communicatedDiagnosis: context lists Claim only, but profile-claimresponse marks it
    # must-support on ClaimResponse.item.
    %r{The extension http://hl7\.org/fhir/us/davinci-pas/StructureDefinition/extension-communicatedDiagnosis( v[\d.]+)? is not allowed to be used at this point \(this element is \[(?:BackboneElement, )?ClaimResponse\.item\]},
    # extension-productOrServiceCodeEnd: context lists Claim.item/ClaimResponse, but
    # profile-servicerequest marks it must-support on ServiceRequest and profile-claimresponse marks
    # it must-support on ClaimResponse.addItem.
    %r{The extension http://hl7\.org/fhir/us/davinci-pas/StructureDefinition/extension-productOrServiceCodeEnd( v[\d.]+)? is not allowed to be used at this point \(this element is \[ServiceRequest\]},
    %r{The extension http://hl7\.org/fhir/us/davinci-pas/StructureDefinition/extension-productOrServiceCodeEnd( v[\d.]+)? is not allowed to be used at this point \(this element is \[(?:BackboneElement, )?ClaimResponse\.addItem\]},
    # extension-itemAuthorizedProvider: context allows ExplanationOfBenefit/ClaimResponse.item only,
    # but profile-claimresponse marks it must-support on the ClaimResponse root.
    %r{The extension http://hl7\.org/fhir/us/davinci-pas/StructureDefinition/extension-itemAuthorizedProvider( v[\d.]+)? is not allowed to be used at this point \(this element is \[ClaimResponse\]},
    # extension-revenueUnitRateLimit/serviceItemRequestType/certificationType: context prohibits
    # ClaimResponse.addItem, but profile-claimresponse marks all three must-support there.
    %r{The extension http://hl7\.org/fhir/us/davinci-pas/StructureDefinition/extension-revenueUnitRateLimit( v[\d.]+)? is not allowed to be used at this point \(this element is \[(?:BackboneElement, )?ClaimResponse\.addItem\]},
    %r{The extension http://hl7\.org/fhir/us/davinci-pas/StructureDefinition/extension-serviceItemRequestType( v[\d.]+)? is not allowed to be used at this point \(this element is \[(?:BackboneElement, )?ClaimResponse\.addItem\]},
    %r{The extension http://hl7\.org/fhir/us/davinci-pas/StructureDefinition/extension-certificationType( v[\d.]+)? is not allowed to be used at this point \(this element is \[(?:BackboneElement, )?ClaimResponse\.addItem\]}
  ].freeze

  # CRD 2.2.1 codes of each CRD value set that CRD 2.1.0's coverage-information extension binds
  # (required bindings only; the extensible ones give warnings). Used by V221_PACKAGE_CONFLICT_SUPPRESSIONS.
  CRD_221_CODES_BY_CRD_210_VALUE_SET = {
    'coverageInfo' => %w[not-covered covered conditional indeterminate],
    'coveragePaDetail' => %w[no-auth auth-needed satisfied performpa conditional indeterminate],
    'AdditionalDocumentation' => %w[clinical admin patient conditional indeterminate],
    'DocReason' => %w[withpa withclaim withorder retain-doc],
    'informationNeeded' => %w[performer location timeframe contract-window detail-code]
  }.freeze

  # PAS 2.2.1 loads CRD 2.2.1, but its only DTR is 2.1.0 (through CDex 2.1.0), which uses CRD 2.1.0, so
  # a DTR 2.2.0 QuestionnaireResponse is checked against DTR 2.1.0 and CRD 2.1.0 definitions. Each
  # pattern is anchored on the 2.1.0 definition and, where the message names one, on codes valid in DTR
  # 2.2.0 or CRD 2.2.1 (dtrx-1 is the exception, see below). Remove once the suites load a PAS version
  # that no longer brings in DTR 2.1.0 (https://github.com/inferno-framework/davinci-pas-test-kit/issues/116).
  V221_PACKAGE_CONFLICT_SUPPRESSIONS = [
    # DTR intendedUse binds CRD 2.1.0's DocReason, so a CRD 2.2.1 DocReason coding, which DTR 2.2.0
    # requires, fails it.
    %r{None of the codings provided are in the value set '[^']*' \(http://hl7\.org/fhir/us/davinci-crd/ValueSet/DocReason\|2\.1\.0\), and a coding from this value set is required\) \(codes = (?:[^()]*, )?http://hl7\.org/fhir/us/davinci-crd/CodeSystem/coverage-information-codes#(?:withpa|withclaim|withorder|retain-doc)(?:, [^()]*)?\)},
    # DTR 2.1.0's QuestionnaireResponse profile pins CRD 2.1.0's coverage-information extension, so
    # each coded sub-extension is checked against the CRD 2.1.0 value set: codes it shares with CRD
    # 2.2.1 are looked up in CRD 2.2.1's CodeSystem/temp, which no longer has them, and codes new in
    # CRD 2.2.1 have no system in the CRD 2.1.0 value set. Suppressed only for a code in the CRD 2.2.1
    # version of the same value set, so a code that is valid elsewhere in coverage-information still
    # fails the binding of the element it is used in.
    *CRD_221_CODES_BY_CRD_210_VALUE_SET.flat_map do |value_set, codes|
      code = "(?:#{codes.map { |c| Regexp.escape(c) }.join('|')})"
      value_set_url = Regexp.escape("http://hl7.org/fhir/us/davinci-crd/ValueSet/#{value_set}|2.1.0")
      [
        /The value provided \('#{code}'\) was not found in the value set '[^']*' \(#{value_set_url}\), and a code is required from this value set/,
        /The System URI could not be determined for the code '#{code}' in the ValueSet '#{value_set_url}'/
      ]
    end,
    # DTR 2.1.0's QuestionnaireResponse profile requires 2..* qr-context; DTR 2.2.0 allows 0..*.
    %r{Slice 'QuestionnaireResponse\.extension:context' for extension 'http://hl7\.org/fhir/us/davinci-dtr/StructureDefinition/qr-context': minimum required = 2, but only found [01] \(from http://hl7\.org/fhir/us/davinci-dtr/StructureDefinition/dtr-questionnaireresponse\|2\.1\.0\)},
    # DTR 2.2.0 replaced the information-origin source code auto with auto-client and auto-server.
    %r{The value provided \('(?:auto-client|auto-server)'\) was not found in the value set '[^']*' \(http://hl7\.org/fhir/us/davinci-dtr/ValueSet/informationOrigins\|2\.1\.0\)},
    # DTR 2.1.0's information-origin invariant dtrx-1 only treats auto as automatic, so a DTR 2.2.0
    # auto-client or auto-server answer without an author, as DTR 2.2.0 requires, fails it. The message
    # doesn't name the source code or, as reported, the DTR version, so this also hides an override or
    # manual answer without an author, which fails dtrx-1 in both versions. DtrInformationOriginConstraint
    # checks dtrx-1 itself and reports those.
    %r{Constraint failed: dtrx-1: 'If source is 'override' or 'manual' then an author SHALL be supplied, otherwise author is prohibited\.' \(defined in http://hl7\.org/fhir/us/davinci-dtr/StructureDefinition/information-origin(?:\|2\.1\.0)?\)}
  ].freeze

  # Matched with the message location. The CodeSystem/temp lookup for a coverage-information code (see
  # above) is reported without its value set, and the same message on a Coding (an intendedUse coding
  # from CodeSystem/temp) is a real error, so this matches code-typed extension values only. A code in
  # the wrong sub-extension is still reported through its binding error.
  V221_LOCATED_PACKAGE_CONFLICT_SUPPRESSIONS = [
    %r{\.extension\[\d+\]\.value\.ofType\(code\)\.code: Unknown code '(?:#{CRD_221_CODES_BY_CRD_210_VALUE_SET.values.flatten.uniq.map { |c| Regexp.escape(c) }.join('|')})' in the CodeSystem 'http://hl7\.org/fhir/us/davinci-crd/CodeSystem/temp' version '2\.2\.1'}
  ].freeze

  # This list captures all validator messages suppressed for the v2.0.1 suites
  # Source: https://hl7.org/fhir/us/davinci-pas/STU2/qa.html#suppressed
  #
  # Some of the messages in this list are generated by the IG publisher and will never actually come from the
  # validator. It was simpler to leave them in than try to filter them out.
  #
  # All messages below are from the linked suppression list except the first one, which relates to the DAF IG.
  # This IG is not relevant to PAS, and so it can safely be ignored as an erroneous output from the validator
  # wrapper.
  #
  # The vast majority of these suppressions are necessary because of Da Vinci PAS profiles that require
  # ValueSets from X12. X12 is proprietary, so we cannot assume the validator has access.
  #
  # Note that some of the components below are regexes to match substrings instead of full string matching,
  # because of potential variance in the message which is expressed with a "%" in the linked suppression list.
  #
  # Also note there is a handful of messages where the official list contains the words "could not be found",
  # where the messages return from the Inferno validator serivce contain the words "is unknown". The
  # corresponding regexes below have a capturing group to account for both cases.
  LEGACY_SUPPRESSIONS = [
    "Global Profile reference 'http://hl7.org/fhir/us/core/StructureDefinition/patient' from IG http://hl7.org/fhir/us/daf|0 could not be resolved, so has not been checked",
    %r{Unable to provide support for code system http://terminology\.hl7\.org/CodeSystem/icd9cm},
    %r{Unable to provide support for code system http://www\.cms\.gov/Medicare/Coding/HCPCSReleaseCodeSets},
    %r{Unable to provide support for code system https://www\.nubc\.org/CodeSystem/TypeOfBill},
    %r{Unable to provide support for code system https://www\.nubc\.org/revenue-code},
    %r{Code System URI 'http://www\.cms\.gov/Medicare/Coding/HCPCSReleaseCodeSets' (could not be found|is unknown) so the code cannot be validated},
    %r{Code System URI 'https://www\.cms\.gov/Medicare/Coding/place-of-service-codes/Place_of_Service_Code_Set' (could not be found|is unknown) so the code cannot be validated},
    "The definition for the Code System with URI 'https://www.cms.gov/Medicare/Coding/place-of-service-codes/Place_of_Service_Code_Set' doesnt provide any codes so the code cannot be validated",
    "The definition for the Code System with URI 'https://www.nubc.org/CodeSystem/PatDischargeStatus' doesnt provide any codes so the code cannot be validated",
    "The definition for the Code System with URI 'https://www.nubc.org/CodeSystem/PointOfOrigin' doesnt provide any codes so the code cannot be validated",
    "The definition for the Code System with URI 'https://www.nubc.org/CodeSystem/PriorityTypeOfAdmitOrVisit' doesnt provide any codes so the code cannot be validated",
    %r{Reference to draft item http://hl7\.org/fhir/standards-status},
    %r{Reference to draft item http://hl7\.org/fhir/us/davinci-pas/CodeSystem/PASTempCodes},
    "The resource status 'draft' and the standards status 'trial-use' may not be consistent and should be reviewed",
    %r{This element does not match any known slice defined in the profile http://hl7\.org/fhir/us/davinci-pas/StructureDefinition/profile-pas-inquiry-request-bundle},
    %r{This element does not match any known slice defined in the profile http://hl7\.org/fhir/us/davinci-pas/StructureDefinition/profile-pas-inquiry-response-bundle},
    %r{This element does not match any known slice defined in the profile http://hl7\.org/fhir/us/davinci-pas/StructureDefinition/profile-pas-request-bundle},
    %r{This element does not match any known slice defined in the profile http://hl7\.org/fhir/us/davinci-pas/StructureDefinition/profile-pas-response-bundle},
    %r{Unable to check whether the code is in the value set http://hl7\.org/fhir/us/davinci-pas/ValueSet/X12278ConditionCategory},
    %r{Unable to check whether the code is in the value set http://hl7\.org/fhir/us/davinci-pas/ValueSet/X12278ConditionCode},
    %r{Unable to check whether the code is in the value set http://hl7\.org/fhir/us/davinci-pas/ValueSet/X12278FollowUpActionCodes},
    %r{Unable to check whether the code is in the value set http://hl7\.org/fhir/us/davinci-pas/ValueSet/X12278LocationType},
    %r{Unable to check whether the code is in the value set http://hl7\.org/fhir/us/davinci-pas/ValueSet/X12278NutritionOralDietType},
    %r{Unable to check whether the code is in the value set http://hl7\.org/fhir/us/davinci-pas/ValueSet/X12278RejectReasonCodes},
    %r{Unable to check whether the code is in the value set http://hl7\.org/fhir/us/davinci-pas/ValueSet/X12278RequestedServiceType},
    'US FHIR Usage rules require that all profiles on Coverage derive from the core US profile',
    'US FHIR Usage rules require that all profiles on PractitionerRole derive from the core US profile',
    'US FHIR Usage rules require that all profiles on ServiceRequest derive from the core US profile',
    %r{Unable to provide support for code system https://codesystem\.x12\.org/005010/1136},
    %r{Unable to provide support for code system https://codesystem\.x12\.org/005010/1321},
    %r{Unable to provide support for code system https://codesystem\.x12\.org/005010/1365},
    %r{Unable to provide support for code system https://codesystem\.x12\.org/005010/755},
    %r{Unable to provide support for code system https://codesystem\.x12\.org/005010/756},
    %r{Unable to provide support for code system https://codesystem\.x12\.org/005010/889},
    %r{Unable to provide support for code system https://codesystem\.x12\.org/005010/901},
    %r{Unable to provide support for code system https://codesystem\.x12\.org/external/886},
    %r{Code System URI 'https://codesystem\.x12\.org/005010/1136' (could not be found|is unknown) so the code cannot be validated},
    %r{Code System URI 'https://codesystem\.x12\.org/005010/1321' (could not be found|is unknown) so the code cannot be validated},
    %r{Code System URI 'https://codesystem\.x12\.org/005010/1322' (could not be found|is unknown) so the code cannot be validated},
    %r{Code System URI 'https://codesystem\.x12\.org/005010/1337' (could not be found|is unknown) so the code cannot be validated},
    %r{Code System URI 'https://codesystem\.x12\.org/005010/1338' (could not be found|is unknown) so the code cannot be validated},
    %r{Code System URI 'https://codesystem\.x12\.org/005010/1345' (could not be found|is unknown) so the code cannot be validated},
    %r{Code System URI 'https://codesystem\.x12\.org/005010/1365' (could not be found|is unknown) so the code cannot be validated},
    %r{Code System URI 'https://codesystem\.x12\.org/005010/1525' (could not be found|is unknown) so the code cannot be validated},
    %r{Code System URI 'https://codesystem\.x12\.org/005010/306' (could not be found|is unknown) so the code cannot be validated},
    %r{Code System URI 'https://codesystem\.x12\.org/005010/584' (could not be found|is unknown) so the code cannot be validated},
    %r{Code System URI 'https://codesystem\.x12\.org/005010/678' (could not be found|is unknown) so the code cannot be validated},
    %r{Code System URI 'https://codesystem\.x12\.org/005010/679' (could not be found|is unknown) so the code cannot be validated},
    %r{Code System URI 'https://codesystem\.x12\.org/005010/755' (could not be found|is unknown) so the code cannot be validated},
    %r{Code System URI 'https://codesystem\.x12\.org/005010/889' (could not be found|is unknown) so the code cannot be validated},
    %r{Code System URI 'https://codesystem\.x12\.org/005010/901' (could not be found|is unknown) so the code cannot be validated},
    %r{Code System URI 'https://codesystem\.x12\.org/005010/923' (could not be found|is unknown) so the code cannot be validated},
    %r{Code System URI 'https://codesystem\.x12\.org/005010/98' (could not be found|is unknown) so the code cannot be validated},
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2000D/INS/1/02/00/1069 on element Coverage.relationship.coding could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2000E/CL1/1/01/00/1315 on element Encounter.type could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2000E/CL1/1/02/00/1314 on element Encounter.hospitalization.admitSource could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2000E/CL1/1/03/00/1352 on element Extension.value[x] could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2000E/CL1/1/04/00/1345 on element Encounter.extension.value[x] could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2000E/CR6/1/01/00/923 on element Extension.extension.value[x] could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2000E/UM/1/01/00/1525 on element Extension.value[x] could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2000E/UM/1/05/01/1362 on element Claim.accident.type could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2000E/UM/1/06/00/1338 on element Extension.value[x] could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2000F/HSD/1/07/00/678 on element Extension.value[x] could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2000F/HSD/1/08/00/679 on element Extension.value[x] could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2000F/SV1/1/20/00/1337 on element Extension.value[x] could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2000F/SV2/1/09/00/1345 on element Claim.item.extension.value[x] could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2000F/UM/1/02/00/1322 on element Extension.value[x] could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2000F/UM/1/03/00/1365 on element Claim.item.category could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2010A/NM1/1/01/00/98 on element Organization.type could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2010C/INS/1/08/00/584 on element Extension.value[x] could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2010EA/NM1/1/01/00/98 on element Claim.careTeam.role could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2010EA/PRV/1/03/00/127 on element Claim.careTeam.qualification could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2010F/NM1/1/01/00/98 on element Claim.careTeam.role could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/request/2010F/PRV/1/03/00/127 on element Claim.careTeam.qualification could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/response/2000D/PWK/1/01/00/755 on element CommunicationRequest.category could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/response/2000F/HCR/1/01/00/306 on element Extension.value[x] could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/response/2010B/NM1/1/01/00/98 on element Organization.type could not be resolved',
    'The valueSet reference https://valueset.x12.org/x217/005010/response/2010EA/NM1/1/01/00/98 on element Extension.extension.value[x] could not be resolved',
    'ValueSet https://valueset.x12.org/x217/005010/request/2000E/CL1/1/01/00/1315 not found',
    'ValueSet https://valueset.x12.org/x217/005010/request/2000E/CL1/1/02/00/1314 not found',
    'ValueSet https://valueset.x12.org/x217/005010/request/2000E/CL1/1/03/00/1352 not found',
    'ValueSet https://valueset.x12.org/x217/005010/request/2000E/CR6/1/01/00/923 not found',
    'ValueSet https://valueset.x12.org/x217/005010/request/2000E/UM/1/01/00/1525 not found',
    'ValueSet https://valueset.x12.org/x217/005010/request/2000E/UM/1/06/00/1338 not found',
    'ValueSet https://valueset.x12.org/x217/005010/request/2000F/HSD/1/07/00/678 not found',
    'ValueSet https://valueset.x12.org/x217/005010/request/2000F/HSD/1/08/00/679 not found',
    'ValueSet https://valueset.x12.org/x217/005010/request/2000F/SV1/1/20/00/1337 not found',
    'ValueSet https://valueset.x12.org/x217/005010/request/2000F/SV2/1/09/00/1345 not found',
    'ValueSet https://valueset.x12.org/x217/005010/request/2000F/UM/1/02/00/1322 not found',
    'ValueSet https://valueset.x12.org/x217/005010/request/2000F/UM/1/03/00/1365 not found',
    'ValueSet https://valueset.x12.org/x217/005010/request/2010A/NM1/1/01/00/98 not found',
    'ValueSet https://valueset.x12.org/x217/005010/request/2010C/INS/1/08/00/584 not found',
    'ValueSet https://valueset.x12.org/x217/005010/response/2000D/PWK/1/01/00/755 not found',
    'ValueSet https://valueset.x12.org/x217/005010/response/2000F/HCR/1/01/00/306 not found',
    'ValueSet https://valueset.x12.org/x217/005010/response/2010B/NM1/1/01/00/98 not found',
    # additional lines added beyond the errors suppressed in the IG
    'http://hl7.org/fhir/5.0/StructureDefinition/extension-Claim.encounter', # validator bug, https://github.com/hapifhir/org.hl7.fhir.core/issues/1556
    'X12278DiagnosisCodes', # ValueSet includes full ICD-10-CM plus unavailable code systems; validator cannot fully expand
    'X12278RequestedServiceType', # X12 code system included in this PAS-defined value set
    'X12278LocationType', # X12 code system included in this PAS-defined value set
    'ValueSet https://valueset.x12.org/x217/005010/response/2010B/NM1/1/01/00/98 not found',
    "Error from http://tx.fhir.org/r4: Error:A definition for the value Set 'http://hl7.org/fhir/us/core/ValueSet/us-core-usps-state|3.1.1' could not be found",
    "A definition for CodeSystem 'https://www.cms.gov/Medicare/Coding/place-of-service-codes/Place_of_Service_Code_Set' could not be found, so the code cannot be validated",
    "A definition for CodeSystem 'http://www.cms.gov/Medicare/Coding/HCPCSReleaseCodeSets' could not be found, so the code cannot be validated",
    'could not be found, so the code cannot be validated',
    'https://www.nubc.org/revenue-code',
    # supress references to draft code systems that the IG references with bindings stronger than example
    # looks to just be the PAS Temp Codes
    'Reference to draft CodeSystem http://hl7.org/fhir/us/davinci-pas/CodeSystem/PASTempCodes',
    # no real content
    /Details for (.+) matching against profile/,
    ': All OK',
    # This was ignored natively in the Inferno validator but needs to be ignored by the test kit with the HL7 validator
    /URL value '.*' does not resolve/,
    # addition validator clean-up based on Bundle sub-validations where Inferno error supression doesn't
    # work. The test kit validates these instances individually as well, so they are still checked,
    # but in a way that Inferno can supress errors
    'Unable to find a match for profile',
    'Unable to find a profile match for',
    # IG defect: extension context definitions for these extensions don't match where the profiles place them
    # extension-authorizationNumber context allows Claim.item only, but profile-claim-base marks it must-support on Claim.extension
    /extension-authorizationNumber( v\d+\.\d+\.\d+)? is not allowed to be used at this point/,
    /extension-administrationReferenceNumber( v\d+\.\d+\.\d+)? is not allowed to be used at this point/,
    /extension-communicatedDiagnosis( v\d+\.\d+\.\d+)? is not allowed to be used at this point/,
    # IG defect: extension-productOrServiceCodeEnd context only lists Claim.item/ClaimResponse, but profile-servicerequest marks it must-support on ServiceRequest
    /extension-productOrServiceCodeEnd( v\d+\.\d+\.\d+)? is not allowed to be used at this point/,
    # IG defect: extension-infoChanged and modifierextension-infoCancelled context only lists Claim.item,
    # but profile-claim-base marks them must-support on Claim.supportingInfo as well
    /extension-infoChanged( v\d+\.\d+\.\d+)? is not allowed to be used at this point/,
    /modifierextension-infoCancelled( v\d+\.\d+\.\d+)? is not allowed to be used at this point/,
    # IG defect: extension-itemAuthorizedProvider context allows ExplanationOfBenefit/ClaimResponse.item only,
    # but profile-claimresponse marks ClaimResponse.extension:authorizedProvider as must-support on ClaimResponse root
    /extension-itemAuthorizedProvider( v\d+\.\d+\.\d+)? is not allowed to be used at this point/,
    # IG defect: extension-revenueUnitRateLimit, extension-serviceItemRequestType, extension-certificationType
    # context prohibits ClaimResponse.addItem, but profile-claimresponse marks all three as must-support there
    /extension-revenueUnitRateLimit( v\d+\.\d+\.\d+)? is not allowed to be used at this point/,
    /extension-serviceItemRequestType( v\d+\.\d+\.\d+)? is not allowed to be used at this point/,
    /extension-certificationType( v\d+\.\d+\.\d+)? is not allowed to be used at this point/
  ].freeze
  # rubocop:enable Layout/LineLength

  # Validator messages are of the form `<ResourceType>: <FHIRPath>: <message>`. This prefix is
  # stripped before matching messages against the suppressions, except the located ones
  # (V221_LOCATED_PACKAGE_CONFLICT_SUPPRESSIONS).
  VALIDATOR_MESSAGE_LOCATION_PREFIX = /\A\S+: \S+: /

  # Matched without the message location, so it doesn't include V221_LOCATED_PACKAGE_CONFLICT_SUPPRESSIONS.
  # Use v221_suppressed_message? to apply every v2.2.1 suppression.
  V221_SUPPRESSED_MESSAGES = Regexp.union(V221_SUPPRESSIONS + V221_PACKAGE_CONFLICT_SUPPRESSIONS)
  V201_SUPPRESSED_MESSAGES = Regexp.union(LEGACY_SUPPRESSIONS + V221_SUPPRESSIONS)

  def self.v221_suppressed_message?(message)
    V221_SUPPRESSED_MESSAGES.match?(message.sub(VALIDATOR_MESSAGE_LOCATION_PREFIX, '')) ||
      V221_LOCATED_PACKAGE_CONFLICT_SUPPRESSIONS.any? { |pattern| pattern.match?(message) }
  end

  def self.v201_suppressed_message?(message)
    V201_SUPPRESSED_MESSAGES.match?(message.sub(VALIDATOR_MESSAGE_LOCATION_PREFIX, ''))
  end
end
