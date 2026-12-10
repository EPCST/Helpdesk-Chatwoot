require 'rails_helper'

RSpec.describe 'Microsoft-only agent sign-in', type: :request do
  let(:account) { create(:account) }
  let(:user) { create(:user, account: account, password: 'Agent123!') }
  let(:policy) { create(:installation_config, name: 'REQUIRE_MICROSOFT_SSO', value: true) }

  around do |example|
    with_modified_env(MICROSOFT_ENTRA_TENANT_ID: '11111111-1111-4111-8111-111111111111', MICROSOFT_ENTRA_CLIENT_ID: 'client',
                      MICROSOFT_ENTRA_CLIENT_SECRET: 'secret') { example.run }
  end

  before { policy }

  it 'switches password sign-in off and back on for an existing user' do
    credentials = { email: user.email, password: 'Agent123!' }
    post '/auth/sign_in', params: credentials, as: :json
    expect(response).to have_http_status(:forbidden)
    expect(response.headers['access-token']).to be_nil

    post '/auth/sign_in', headers: credentials.transform_keys(&:to_s), as: :json
    expect(response).to have_http_status(:forbidden)
    expect(response.headers['access-token']).to be_nil

    policy.update!(value: 'false')
    post '/auth/sign_in', params: credentials, as: :json
    expect(response).to have_http_status(:success)
    expect(response.headers['access-token']).to be_present
  end

  it 'accepts only Microsoft handoffs and keeps them single-use' do
    post '/auth/sign_in', params: { email: user.email, sso_auth_token: user.generate_sso_auth_token }, as: :json
    expect(response).to have_http_status(:forbidden)

    credentials = { email: user.email, sso_auth_token: user.generate_sso_auth_token(purpose: 'microsoft_entra') }
    post '/auth/sign_in', params: credentials, as: :json
    expect(response).to have_http_status(:success)
    expect(response.headers['access-token']).to be_present

    post '/auth/sign_in', params: credentials, as: :json
    expect(response).to have_http_status(:forbidden)
  end

  it 'completes Microsoft MFA and rejects an outstanding password MFA challenge' do
    user.enable_two_factor!
    user.update!(otp_required_for_login: true)
    password_token = Mfa::TokenService.new(user: user).generate_token
    post '/auth/sign_in', params: { mfa_token: password_token, otp_code: user.current_otp }, as: :json
    expect(response).to have_http_status(:forbidden)

    post '/auth/sign_in', params: { email: user.email, sso_auth_token: user.generate_sso_auth_token(purpose: 'microsoft_entra') }, as: :json
    expect(response).to have_http_status(:partial_content)
    post '/auth/sign_in', params: { mfa_token: response.parsed_body.fetch('mfa_token'), otp_code: user.current_otp }, as: :json
    expect(response).to have_http_status(:success)
    expect(response.headers['access-token']).to be_present
  end

  it 'completes enforced enrolment after a Microsoft handoff' do
    account.update!(enforce_mfa: true)
    post '/auth/sign_in', params: { email: user.email, sso_auth_token: user.generate_sso_auth_token(purpose: 'microsoft_entra') }, as: :json
    expect(response).to have_http_status(:partial_content)
    post '/auth/sign_in', params: { mfa_setup_token: response.parsed_body.fetch('mfa_setup_token'), otp_code: user.reload.current_otp }, as: :json
    expect(response).to have_http_status(:success)
    expect(response.headers['access-token']).to be_present
  end

  it 'rejects password recovery and anonymous registration across supported endpoints' do
    token = user.send(:set_reset_password_token)
    post '/auth/password', params: { email: user.email }, as: :json
    expect(response).to have_http_status(:forbidden)
    put '/auth/password', params: { reset_password_token: token, password: 'Changed123!', password_confirmation: 'Changed123!' }, as: :json
    expect(response).to have_http_status(:forbidden)
    expect(user.reload.valid_password?('Agent123!')).to be(true)
    %w[/auth /api/v1/accounts /api/v2/accounts].each do |path|
      post path, params: { email: 'new@example.com', password: 'Agent123!' }, as: :json
      expect(response).to have_http_status(:forbidden)
      expect(response.headers['access-token']).to be_nil
    end
  end

  it 'confirms an email address and directs the user to Microsoft without issuing a session' do
    user.update!(confirmed_at: nil, confirmation_token: 'email-confirmation')
    post '/auth/confirmation', params: { confirmation_token: 'email-confirmation' }, as: :json
    expect(response).to have_http_status(:success)
    expect(response.parsed_body).to eq('redirect_url' => '/app/login')
    expect(response.headers['access-token']).to be_nil
    expect(user.reload).to be_confirmed
  end

  it 'allows disabling the requirement when the Entra configuration is missing' do
    with_modified_env(MICROSOFT_ENTRA_CLIENT_ID: nil) do
      expect(policy.update(value: false)).to be(true)
      expect(policy.update(value: true)).to be(false)
      expect(policy.errors[:value]).to be_present
      expect(MicrosoftEntra.required?).to be(false)
    end
  end
end
