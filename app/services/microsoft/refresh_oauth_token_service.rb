class Microsoft::RefreshOauthTokenService < BaseRefreshOauthTokenService
  private

  def oauth_client
    Microsoft::OutlookClient.build
  end
end
