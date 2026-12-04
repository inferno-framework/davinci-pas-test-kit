RSpec.describe DaVinciPASTestKit::DtrInformationOriginConstraint do
  let(:test_instance) do
    Class.new { include DaVinciPASTestKit::DtrInformationOriginConstraint }.new
  end

  def constraint_messages(resource, version: 'v2.2.1')
    test_instance.information_origin_constraint_messages(resource, version)
  end

  def information_origin(source, author: false)
    sub_extensions = []
    sub_extensions << FHIR::Extension.new(url: 'source', valueCode: source) if source
    if author
      # The author is a complex extension; its practitioner sub-extension holds the reference.
      practitioner = FHIR::Extension.new(url: 'practitioner', valueReference: { reference: 'Practitioner/p1' })
      sub_extensions << FHIR::Extension.new(url: 'author', extension: [practitioner])
    end
    FHIR::Extension.new(url: DaVinciPASTestKit::PASConstants::DTR_INFORMATION_ORIGIN_EXTENSION_URL,
                        extension: sub_extensions)
  end

  def questionnaire_response(*origins)
    answer = FHIR::QuestionnaireResponse::Item::Answer.new(valueString: 'x', extension: origins)
    FHIR::QuestionnaireResponse.new(id: 'dtr-qr', status: 'completed',
                                    item: [FHIR::QuestionnaireResponse::Item.new(linkId: '1', answer: [answer])])
  end

  describe 'automatic sources' do
    %w[auto auto-client auto-server].each do |source|
      it "passes for #{source} without an author" do
        expect(constraint_messages(questionnaire_response(information_origin(source)))).to be_empty
      end

      it "fails for #{source} with an author" do
        messages = constraint_messages(questionnaire_response(information_origin(source, author: true)))
        expect(messages.map { |message| message[:message] })
          .to contain_exactly(include("Found `source` `#{source}` with an `author`."))
      end
    end
  end

  describe 'manual and override sources' do
    %w[manual override].each do |source|
      it "passes for #{source} with an author" do
        expect(constraint_messages(questionnaire_response(information_origin(source, author: true)))).to be_empty
      end

      it "fails for #{source} without an author" do
        messages = constraint_messages(questionnaire_response(information_origin(source)))
        expect(messages).to contain_exactly(
          type: 'error',
          message: 'QuestionnaireResponse/dtr-qr: QuestionnaireResponse.item[0].answer[0].extension[0]: ' \
                   '`information-origin` invariant dtrx-1 failed: if `source` is `override` or `manual` then ' \
                   'an `author` SHALL be supplied, otherwise `author` is prohibited (only `auto`, `auto-client` and ' \
                   '`auto-server` count as automatic). ' \
                   "Found `source` `#{source}` without an `author`."
        )
      end
    end
  end

  it 'fails for an information-origin without a source or an author' do
    messages = constraint_messages(questionnaire_response(information_origin(nil)))
    expect(messages.map { |message| message[:message] })
      .to contain_exactly(include('Found no `source` and no `author`.'))
  end

  it 'fails for an unknown source code without an author, which fails dtrx-1 in both DTR versions' do
    messages = constraint_messages(questionnaire_response(information_origin('foo')))
    expect(messages.map { |message| message[:message] })
      .to contain_exactly(include('Found `source` `foo` without an `author`.'))
  end

  it 'passes for an author without a source, which the validator reports as a missing source' do
    expect(constraint_messages(questionnaire_response(information_origin(nil, author: true)))).to be_empty
  end

  it 'skips a Bundle entry without a resource' do
    bundle = FHIR::Bundle.new(id: 'b1', entry: [FHIR::Bundle::Entry.new(fullUrl: 'urn:uuid:missing')])
    expect(constraint_messages(bundle)).to be_empty
  end

  it 'reports each failing information-origin and ignores other extensions' do
    other = FHIR::Extension.new(url: 'http://example.org/other', valueString: 'manual')
    resource = questionnaire_response(other, information_origin('manual'), information_origin('auto-client'),
                                      information_origin('override'))
    locations = constraint_messages(resource).map { |message| message[:message].split(': ')[1] }
    expect(locations).to eq(['QuestionnaireResponse.item[0].answer[0].extension[1]',
                             'QuestionnaireResponse.item[0].answer[0].extension[3]'])
  end

  it 'checks answers in nested items, and items nested in answers' do
    inner_answer = FHIR::QuestionnaireResponse::Item::Answer.new(valueString: 'y',
                                                                 extension: [information_origin('manual')])
    nested_in_answer = FHIR::QuestionnaireResponse::Item.new(linkId: '1.1.1', answer: [inner_answer])
    outer_answer = FHIR::QuestionnaireResponse::Item::Answer.new(valueString: 'x', item: [nested_in_answer])
    child = FHIR::QuestionnaireResponse::Item.new(linkId: '1.1', answer: [outer_answer])
    resource = FHIR::QuestionnaireResponse.new(id: 'dtr-qr', item: [FHIR::QuestionnaireResponse::Item.new(
      linkId: '1', item: [child]
    )])
    locations = constraint_messages(resource).map { |message| message[:message].split(': ')[1] }
    expect(locations).to eq(['QuestionnaireResponse.item[0].item[0].answer[0].item[0].answer[0].extension[0]'])
  end

  it 'checks a QuestionnaireResponse in a DTR QuestionnaireResponse Bundle, located as the validator does' do
    bundle = FHIR::Bundle.new(id: 'dtr-qr-bundle', type: 'collection', entry: [
                                FHIR::Bundle::Entry.new(resource: questionnaire_response(information_origin('manual')))
                              ])
    expect(constraint_messages(bundle).map { |message| message[:message] }).to contain_exactly(
      start_with('Bundle/dtr-qr-bundle: Bundle.entry[0].resource/*QuestionnaireResponse/dtr-qr*/.item[0].answer[0]' \
                 '.extension[0]: `information-origin` invariant dtrx-1 failed:')
    )
  end

  it 'checks a QuestionnaireResponse contained in another resource' do
    claim = FHIR::Claim.new(id: 'claim-1', contained: [questionnaire_response(information_origin('manual'))])
    expect(constraint_messages(claim).map { |message| message[:message] }).to contain_exactly(
      start_with('Claim/claim-1: Claim.contained[0]/*QuestionnaireResponse/dtr-qr*/.item[0].answer[0].extension[0]: ' \
                 '`information-origin` invariant dtrx-1 failed:')
    )
  end

  it 'checks a QuestionnaireResponse contained in a Bundle entry' do
    claim = FHIR::Claim.new(id: 'claim-1', contained: [questionnaire_response(information_origin('manual'))])
    bundle = FHIR::Bundle.new(id: 'b1', entry: [FHIR::Bundle::Entry.new(resource: claim)])
    expect(constraint_messages(bundle).map { |message| message[:message] }).to contain_exactly(
      start_with('Bundle/b1: Bundle.entry[0].resource/*Claim/claim-1*/.contained[0]/*QuestionnaireResponse/dtr-qr*/' \
                 '.item[0].answer[0].extension[0]:')
    )
  end

  it 'checks a QuestionnaireResponse in a Bundle inside a Bundle' do
    inner = FHIR::Bundle.new(id: 'inner', entry: [
                               FHIR::Bundle::Entry.new(resource: questionnaire_response(information_origin('manual')))
                             ])
    outer = FHIR::Bundle.new(id: 'outer', entry: [FHIR::Bundle::Entry.new(resource: inner)])
    expect(constraint_messages(outer).map { |message| message[:message] }).to contain_exactly(
      start_with('Bundle/outer: Bundle.entry[0].resource/*Bundle/inner*/.entry[0].resource/' \
                 '*QuestionnaireResponse/dtr-qr*/.item[0].answer[0].extension[0]:')
    )
  end

  it 'ignores other resources' do
    expect(constraint_messages(FHIR::Claim.new(id: 'c1'))).to be_empty
    expect(constraint_messages(FHIR::Bundle.new(id: 'b1', entry: [FHIR::Bundle::Entry.new(
      resource: FHIR::Patient.new(id: 'p1')
    )]))).to be_empty
  end

  it 'does not check v2.0.1 requests' do
    resource = questionnaire_response(information_origin('manual'))
    expect(constraint_messages(resource, version: 'v2.0.1')).to be_empty
  end

  it 'reports a message the v2.2.1 suppressions do not exclude' do
    message = constraint_messages(questionnaire_response(information_origin('manual'))).first[:message]
    expect(DaVinciPASTestKit.v221_suppressed_message?(message)).to be false
  end
end
