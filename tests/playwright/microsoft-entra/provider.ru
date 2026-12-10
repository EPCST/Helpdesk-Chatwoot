# Local test server for the Microsoft browser flow. Only the identity provider is simulated.
abort 'Requires an isolated test database' unless ENV['RAILS_ENV'] == 'test' && ENV.fetch('POSTGRES_DATABASE').end_with?('_test')
require_relative '../../../config/environment'
require 'webmock'
abort 'Database configuration mismatch' unless ActiveRecord::Base.connection_db_config.database == ENV.fetch('POSTGRES_DATABASE')

OmniAuth.config.failure_raise_out_environments = []
ActionController::Base.allow_forgery_protection = true
WebMock.enable!
WebMock.disable_net_connect!(allow_localhost: true)

tenant = MicrosoftEntra.tenant_id
client = ENV.fetch('MICROSOFT_ENTRA_CLIENT_ID')
issuer = "https://login.microsoftonline.com/#{tenant}/v2.0"
endpoint = "https://login.microsoftonline.com/#{tenant}/oauth2/v2.0"
keys = JWT::JWK.new(OpenSSL::PKey::RSA.generate(2048))
agent_oid = '33333333-3333-4333-8333-333333333333'
identity = "#{tenant}/#{agent_oid}"
user = User.find_by(microsoft_entra_identity: identity)
unless user
  account = Account.create!(name: 'Entra browser test')
  user = User.new(email: 'microsoft-browser@example.test', name: 'Entra agent', password: "#{SecureRandom.hex(24)}Aa1!",
                  microsoft_entra_identity: identity)
  user.skip_confirmation!
  user.save!
  account.account_users.create!(user: user, role: :administrator)
end

headers = { 'Content-Type' => 'application/json' }
metadata = {
  issuer: issuer, authorization_endpoint: "#{endpoint}/authorize", token_endpoint: "#{endpoint}/token",
  jwks_uri: "#{issuer}/keys", userinfo_endpoint: 'https://graph.microsoft.com/oidc/userinfo',
  response_types_supported: ['code'], subject_types_supported: ['pairwise'], id_token_signing_alg_values_supported: ['RS256']
}
WebMock.stub_request(:get, "#{issuer}/.well-known/openid-configuration").to_return(headers: headers, body: metadata.to_json)
WebMock.stub_request(:get, "#{issuer}/keys").to_return(headers: headers, body: { keys: [keys.export] }.to_json)
WebMock.stub_request(:get, 'https://graph.microsoft.com/oidc/userinfo').to_return(headers: headers, body: { sub: 'test-subject' }.to_json)
WebMock.stub_request(:post, "#{endpoint}/token").to_return do |request|
  params = Rack::Utils.parse_query(request.body)
  nonce, challenge = params.fetch('code').split('.')
  verifier = Base64.urlsafe_encode64(Digest::SHA256.digest(params.fetch('code_verifier')), padding: false)
  raise 'PKCE verification failed' unless verifier == challenge

  claims = { iss: issuer, aud: client, sub: 'test-subject', tid: tenant, oid: agent_oid,
             nonce: nonce, exp: 5.minutes.from_now.to_i, iat: Time.now.to_i }
  token = JWT.encode(claims, keys.signing_key, 'RS256', kid: keys.kid)
  { headers: headers, body: { access_token: 'test-access-token', token_type: 'Bearer', id_token: token }.to_json }
end

run Rails.application
