# OmniAuth configuration
# Sets the full host URL for callbacks and proper redirect handling
OmniAuth.config.full_host = ENV.fetch('FRONTEND_URL', 'http://localhost:3000')

Rails.application.config.middleware.use OmniAuth::Builder do
  provider :google_oauth2, ENV.fetch('GOOGLE_OAUTH_CLIENT_ID', nil), ENV.fetch('GOOGLE_OAUTH_CLIENT_SECRET', nil), {
    provider_ignores_state: true
  }
end

require_relative '../../lib/microsoft_entra'

if MicrosoftEntra.configured?
  require 'devise/omniauth'

  # Devise normally handles failures for all strategies, including those mounted outside Devise.
  devise_failure = OmniAuth.config.on_failure
  OmniAuth.config.on_failure = lambda do |env|
    if env['omniauth.error.strategy']&.name == 'microsoft_entra'
      Microsoft::SignInsController.action(:failure).call(env)
    else
      devise_failure.call(env)
    end
  end

  Rails.application.config.middleware.use OmniAuth::Builder do
    provider :openid_connect,
             name: 'microsoft_entra',
             issuer: "https://login.microsoftonline.com/#{MicrosoftEntra.tenant_id}/v2.0",
             discovery: true,
             pkce: true,
             prompt: 'select_account',
             scope: %i[openid profile],
             client_signing_alg: :RS256,
             client_auth_method: :post,
             client_options: {
               identifier: ENV.fetch('MICROSOFT_ENTRA_CLIENT_ID'),
               secret: ENV.fetch('MICROSOFT_ENTRA_CLIENT_SECRET'),
               redirect_uri: "#{ENV.fetch('FRONTEND_URL').chomp('/')}#{MicrosoftEntra::CALLBACK_PATH}"
             }
  end
elsif %w[MICROSOFT_ENTRA_TENANT_ID MICROSOFT_ENTRA_CLIENT_ID MICROSOFT_ENTRA_CLIENT_SECRET].any? { |key| ENV[key].present? }
  raise ArgumentError, 'Microsoft Entra sign-in requires a tenant GUID, client ID and client secret'
end
