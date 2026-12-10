class Microsoft::OutlookClient
  def self.mailbox_state_verifier
    Rails.application.message_verifier('microsoft-outlook-mailbox')
  end

  def self.build
    tenant = MicrosoftEntra.tenant_id.presence || 'common'
    OAuth2::Client.new(GlobalConfigService.load('AZURE_APP_ID', nil), GlobalConfigService.load('AZURE_APP_SECRET', nil),
                       site: 'https://login.microsoftonline.com',
                       authorize_url: "/#{tenant}/oauth2/v2.0/authorize",
                       token_url: "/#{tenant}/oauth2/v2.0/token")
  end
end
