RSpec.describe DaVinciPASTestKit::PASConstants do
  describe '.pas_v2_2?' do
    it 'is true for PAS v2.2 versions, with or without the v prefix' do
      %w[v2.2.1 2.2.1 2.2 v2.2.0].each { |version| expect(described_class.pas_v2_2?(version)).to be true }
    end

    it 'is false for other versions and nil' do
      ['v2.0.1', '2.0.1', '2.20', '2.3.0', nil].each do |version|
        expect(described_class.pas_v2_2?(version)).to be false
      end
    end
  end
end
