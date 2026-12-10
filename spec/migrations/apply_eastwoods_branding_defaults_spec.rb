require 'rails_helper'
require Rails.root.join('db/migrate/20261210205429_apply_eastwoods_branding_defaults')

RSpec.describe ApplyEastwoodsBrandingDefaults do
  it 'updates stock branding, preserves custom values, and restores stock values on rollback' do
    name = create(:installation_config, name: 'BRAND_NAME', value: 'Chatwoot')
    logo = create(:installation_config, name: 'LOGO', value: '/brand-assets/logo.svg')
    custom = create(:installation_config, name: 'LOGO_DARK', value: '/custom/dark.svg')

    described_class.new.up
    expect(name.reload.value).to eq('Eastwoods Helpdesk')
    expect(logo.reload.value).to eq('/brand-assets/eastwoods-helpdesk.png')
    expect(custom.reload.value).to eq('/custom/dark.svg')

    name.update!(value: 'Custom Helpdesk')
    described_class.new.down
    expect(name.reload.value).to eq('Custom Helpdesk')
    expect(logo.reload.value).to eq('/brand-assets/logo.svg')
    expect(custom.reload.value).to eq('/custom/dark.svg')
  end
end
