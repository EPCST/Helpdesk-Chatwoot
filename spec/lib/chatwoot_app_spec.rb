require 'rails_helper'
require 'chatwoot_hub'

RSpec.describe ChatwootApp do
  describe '.hide_enterprise_links?' do
    it 'hides links on a self-hosted install and lets the operator restore them' do
      allow(described_class).to receive(:chatwoot_cloud?).and_return(false)
      with_modified_env(HIDE_ENTERPRISE_LINKS: nil) { expect(described_class.hide_enterprise_links?).to be(true) }
      with_modified_env(HIDE_ENTERPRISE_LINKS: 'false') { expect(described_class.hide_enterprise_links?).to be(false) }
    end

    it 'keeps cloud navigation available' do
      allow(described_class).to receive(:chatwoot_cloud?).and_return(true)
      with_modified_env(HIDE_ENTERPRISE_LINKS: 'true') { expect(described_class.hide_enterprise_links?).to be(false) }
    end
  end

  describe '.self_hosted_paid?' do
    let!(:chatwoot_hub) { ChatwootHub }

    before do
      allow(described_class).to receive(:enterprise?).and_return(true)
      allow(described_class).to receive(:chatwoot_cloud?).and_return(false)
    end

    %w[premium enterprise].each do |plan|
      it "allows self-hosted #{plan}" do
        allow(chatwoot_hub).to receive(:pricing_plan).and_return(plan)

        expect(described_class.self_hosted_paid?).to be(true)
      end
    end

    ['community', '', nil, 'unexpected'].each do |plan|
      it "rejects #{plan.inspect}" do
        allow(chatwoot_hub).to receive(:pricing_plan).and_return(plan)

        expect(described_class.self_hosted_paid?).to be(false)
      end
    end

    it 'excludes Cloud' do
      allow(described_class).to receive(:chatwoot_cloud?).and_return(true)
      allow(chatwoot_hub).to receive(:pricing_plan).and_return('enterprise')

      expect(described_class.self_hosted_paid?).to be(false)
    end

    it 'requires enterprise code' do
      allow(described_class).to receive(:enterprise?).and_return(false)
      allow(chatwoot_hub).to receive(:pricing_plan).and_return('premium')

      expect(described_class.self_hosted_paid?).to be(false)
    end
  end
end
