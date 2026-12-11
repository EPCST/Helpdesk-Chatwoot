class Microsoft::OutlookClient
  def self.client_id
    GlobalConfig.get_value('AZURE_APP_ID').presence || ENV['AZURE_APP_ID'].presence
  end

  def self.mailbox_state_verifier
    Rails.application.message_verifier('microsoft-outlook-mailbox')
  end

  def self.build
    tenant = MicrosoftEntra.tenant_id.presence || 'common'
    client_secret = GlobalConfig.get_value('AZURE_APP_SECRET').presence || ENV['AZURE_APP_SECRET'].presence
    OAuth2::Client.new(client_id, client_secret,
                       site: 'https://login.microsoftonline.com',
                       authorize_url: "/#{tenant}/oauth2/v2.0/authorize",
                       token_url: "/#{tenant}/oauth2/v2.0/token")
  end
end
