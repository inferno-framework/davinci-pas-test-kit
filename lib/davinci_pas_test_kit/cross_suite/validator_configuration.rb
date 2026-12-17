module DaVinciPASTestKit
  # Shared FHIR resource validator configuration for the PAS suites.

  # IGs loaded by the validators in each version's suites.
  V201_VALIDATOR_IGS = ['hl7.fhir.us.davinci-pas#2.0.1'].freeze
  V221_VALIDATOR_IGS = ['hl7.fhir.us.davinci-pas#2.2.1', 'hl7.fhir.us.core#6.1.0'].freeze

  # The validator for resources Inferno sends to the system under test, which may be tester-provided.
  # It doesn't allow extensions beyond those defined in the IGs it loads, so that the system under
  # test drives its behavior only from standard information. Defined by the client and server suites.
  # Bundles should be validated with it using PasBundleValidation#perform_no_custom_extensions_validation.
  NO_CUSTOM_EXTENSIONS_VALIDATOR = :no_custom_extensions

  # The validator for DTR QuestionnaireResponse Bundles in the v2.2.1 suites. PAS 2.2.1 doesn't depend on
  # DTR (DTR 2.2.0 depends on PAS 2.2.1), and the only DTR it loads is 2.1.0, through CDex 2.1.0, so these
  # Bundles are validated against DTR 2.2.0's DTR QuestionnaireResponse Bundle profile instead. It uses no
  # PAS message filters, since those are for PAS content. See PasBundleValidation#entry_validation_settings.
  DTR_QR_BUNDLE_VALIDATOR = :dtr_qr_bundle
  V221_DTR_VALIDATOR_IGS = ['hl7.fhir.us.davinci-dtr#2.2.0'].freeze

  # SNOMED CT US Edition, used by the validators for SNOMED CT code validation.
  SNOMED_CT_US_EDITION = '731000124108'.freeze
end
