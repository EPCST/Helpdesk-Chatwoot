require 'rails_helper'

RSpec.describe Microsoft::OutlookClient do
  after { GlobalConfig.invalidate_cache('AZURE_APP_ID', 'AZURE_APP_SECRET') }

  around do |example|
    with_modified_env(AZURE_APP_ID: 'env-client', AZURE_APP_SECRET: 'env-secret') { example.run }
  end

  it 'uses runtime credentials when the saved Outlook settings are blank' do
    create(:installation_config, name: 'AZURE_APP_ID', value: nil)
    create(:installation_config, name: 'AZURE_APP_SECRET', value: '')

    client = described_class.build
    expect(client.id).to eq('env-client')
    expect(client.secret).to eq('env-secret')
  end

  it 'uses credentials saved in Super Admin ahead of the environment' do
    create(:installation_config, name: 'AZURE_APP_ID', value: 'saved-client')
    create(:installation_config, name: 'AZURE_APP_SECRET', value: 'saved-secret')

    client = described_class.build
    expect(client.id).to eq('saved-client')
    expect(client.secret).to eq('saved-secret')
  end

  it 'leaves Outlook unconfigured when only staff sign-in credentials are set' do
    with_modified_env(AZURE_APP_ID: nil, AZURE_APP_SECRET: nil,
                      MICROSOFT_ENTRA_CLIENT_ID: 'staff-client', MICROSOFT_ENTRA_CLIENT_SECRET: 'staff-secret') do
      client = described_class.build
      expect(client.id).to be_nil
      expect(client.secret).to be_nil
    end
  end
end
