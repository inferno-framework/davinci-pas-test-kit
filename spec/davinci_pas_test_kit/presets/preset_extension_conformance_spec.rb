require 'json'
require 'rubygems/package'
require 'zlib'

# Guards all shipped presets in config/presets/ against the bundled HL7 Da Vinci PAS
# StructureDefinitions: every PAS StructureDefinition canonical URL must exist in the
# matching IG package, complex PAS extensions must carry their required sub-extensions
# without a forbidden top-level value[x], and the v2.2.1 server loopback preset's
# must-support $submit bundles must not carry unrecognized extension URLs.
RSpec.describe DaVinciPASTestKit::DaVinciPASV221::PasNoCustomExtensionsTest do
  let(:suite_id) { 'davinci_pas_server_suite_v221' }
  let(:presets_dir) { File.expand_path('../../../config/presets', __dir__) }
  let(:igs_dir) { File.expand_path('../../../lib/davinci_pas_test_kit/igs', __dir__) }
  let(:pas_sd_prefix) { 'http://hl7.org/fhir/us/davinci-pas/StructureDefinition/' }
  let(:pas_v201_sds) { load_pas_structure_definitions('davinci_pas_2.0.1.tgz') }
  let(:pas_v221_sds) { load_pas_structure_definitions('davinci_pas_2.2.1.tgz') }
  let(:pas_v201_ext_specs) { extension_specs_for(pas_v201_sds) }
  let(:pas_v221_ext_specs) { extension_specs_for(pas_v221_sds) }

  def load_pas_structure_definitions(tgz_filename)
    structure_definitions = {}

    Zlib::GzipReader.open(File.join(igs_dir, tgz_filename)) do |gz|
      Gem::Package::TarReader.new(gz) do |tar|
        tar.each do |entry|
          next unless entry.file? && entry.full_name.end_with?('.json')
          next if entry.full_name.include?('/example')

          raw = entry.read.force_encoding('UTF-8').delete_prefix("\uFEFF")
          resource = JSON.parse(raw)
          next unless resource.is_a?(Hash) && resource['resourceType'] == 'StructureDefinition'

          structure_definitions[resource['url']] = resource
        end
      end
    end

    structure_definitions
  end

  def extension_specs_for(structure_definitions)
    structure_definitions.each_with_object({}) do |(url, sd), specs|
      next unless sd['type'] == 'Extension'

      elements = sd.dig('snapshot', 'element') || []
      ext_slice = elements.find { |el| el['id'] == 'Extension.extension' }
      val_slice = elements.find { |el| el['id'] == 'Extension.value[x]' }

      specs[url] = {
        ext_min: ext_slice ? ext_slice['min'].to_i : 0,
        val_max: val_slice ? val_slice['max'] : nil,
        subs: extract_sub_extension_specs(elements)
      }
    end
  end

  def extract_sub_extension_specs(elements)
    elements.each_with_object({}) do |el, subs|
      id = el['id'].to_s
      next unless id.start_with?('Extension.extension:') && id.count('.') == 1
      next if el['sliceName'].nil?

      profiles = Array(el['type']).flat_map { |t| Array(t['profile']) }.map { |p| p.split('|', 2).first }
      subs[el['sliceName']] = { min: el['min'].to_i, profiles: profiles }
    end
  end

  def collect_extension_violations(node, location, structure_definitions, extension_specs, violations)
    if json_str?(node)
      return collect_from_json_string(node, location, structure_definitions, extension_specs, violations)
    end
    return collect_from_array(node, location, structure_definitions, extension_specs, violations) if node.is_a?(Array)
    return unless node.is_a?(Hash)

    check_extension_node(node, location, structure_definitions, extension_specs, violations)
    node.each do |key, value|
      collect_extension_violations(value, "#{location}.#{key}", structure_definitions, extension_specs, violations)
    end
  end

  def json_str?(node)
    node.is_a?(String) && node.lstrip.start_with?('{', '[')
  end

  def collect_from_json_string(str, location, structure_definitions, extension_specs, violations)
    collect_extension_violations(JSON.parse(str), location, structure_definitions, extension_specs, violations)
  rescue JSON::ParserError
    nil
  end

  def collect_from_array(array, location, structure_definitions, extension_specs, violations)
    array.each_with_index do |item, index|
      collect_extension_violations(item, "#{location}[#{index}]", structure_definitions, extension_specs, violations)
    end
  end

  def check_extension_node(node, location, structure_definitions, extension_specs, violations)
    url = node['url']
    return unless url.is_a?(String) && url.start_with?(pas_sd_prefix)

    unless structure_definitions.key?(url)
      violations << "#{location}: unknown StructureDefinition URL #{url}"
      return
    end

    spec = extension_specs[url]
    return unless spec

    check_forbidden_value(node, url, spec, location, violations)
    check_complex_sub_extensions(node, url, spec, location, violations) if spec[:subs].any?
  end

  def check_forbidden_value(node, url, spec, location, violations)
    value_keys = node.keys.select { |k| k.start_with?('value') }
    return unless spec[:val_max] == '0' && value_keys.any?

    violations << "#{location}: #{url} prohibits value[x] (0..0) but has #{value_keys.join(', ')}"
  end

  def check_complex_sub_extensions(node, url, spec, location, violations)
    sub_exts = Array(node['extension']).grep(Hash)
    seen_urls = sub_exts.filter_map { |s| s['url'] }

    if sub_exts.length < spec[:ext_min]
      violations << "#{location}: #{url} has #{sub_exts.length} sub-extension(s), requires >= #{spec[:ext_min]}"
    end

    check_required_sub_extensions(url, spec, seen_urls, location, violations)
    check_unknown_sub_extensions(url, spec, seen_urls, location, violations)
  end

  def check_required_sub_extensions(url, spec, seen_urls, location, violations)
    spec[:subs].each do |slice_name, info|
      next unless info[:min] >= 1
      next if seen_urls.include?(slice_name)
      next if seen_urls.any? { |seen| info[:profiles].include?(seen) }

      violations << "#{location}: #{url} missing required sub-extension '#{slice_name}' (found #{seen_urls})"
    end
  end

  def check_unknown_sub_extensions(url, spec, seen_urls, location, violations)
    allowed_profiles = spec[:subs].values.flat_map { |info| info[:profiles] }
    seen_urls.each do |sub_url|
      next if spec[:subs].key?(sub_url) || allowed_profiles.include?(sub_url)

      violations << "#{location}: #{url} has unknown sub-extension '#{sub_url}'"
    end
  end

  Dir.children(File.expand_path('../../../config/presets', __dir__)).sort.each do |filename|
    next unless File.file?(File.expand_path("../../../config/presets/#{filename}", __dir__))

    it "uses only valid PAS extension definitions and required sub-extensions in #{filename}" do
      use_v201 = filename.include?('201')
      sds = use_v201 ? pas_v201_sds : pas_v221_sds
      ext_specs = use_v201 ? pas_v201_ext_specs : pas_v221_ext_specs
      raw = File.read(File.join(presets_dir, filename)).gsub(/<%=?.*?%>/m, 'http://example.org')
      data = JSON.parse(raw)
      violations = []

      Array(data['inputs']).each do |input|
        collect_extension_violations(input['value'], input['name'].to_s, sds, ext_specs, violations)
      end

      expect(violations).to be_empty, violations.join("\n")
    end
  end

  it 'keeps must_support_pa_submit_request_payload in the v2.2.1 server preset free of unrecognized extensions' do
    raw = File.read(File.join(presets_dir, 'pas_server_v221_run_against_pas_client.json.erb'))
    data = JSON.parse(raw.gsub(/<%=?.*?%>/m, 'http://example.org'))
    payload = data['inputs'].find { |input| input['name'] == 'must_support_pa_submit_request_payload' }['value']
    bundles = JSON.parse(payload).map { |bundle_hash| FHIR.from_contents(bundle_hash.to_json) }
    test_instance = described_class.new

    unknown = bundles.flat_map { |bundle| test_instance.custom_extensions(bundle) }.uniq
    expect(unknown).to be_empty
  end
end
