require 'rails_helper'

RSpec.describe Microsoft::SignInsController do
  let(:tenant) { SecureRandom.uuid }
  let(:object_id_claim) { SecureRandom.uuid }
  let(:account) { create(:account) }
  let!(:user) { create(:user, account: account, microsoft_entra_identity: "#{tenant}/#{object_id_claim}") }
  let(:claims) { { tid: tenant, oid: object_id_claim } }
  let(:auth) { OmniAuth::AuthHash.new(provider: 'microsoft_entra', credentials: { id_token: 'verified-by-middleware' }, extra: { raw_info: claims }) }

  around do |example|
    with_modified_env(MICROSOFT_ENTRA_TENANT_ID: tenant, MICROSOFT_ENTRA_CLIENT_ID: SecureRandom.uuid,
                      MICROSOFT_ENTRA_CLIENT_SECRET: 'test', FRONTEND_URL: 'http://test.host') { example.run }
  end

  before { request.env['omniauth.auth'] = auth }

  it 'issues a Microsoft session handoff to the confirmed member linked by tenant and object ID' do
    get :show

    parameters = Rack::Utils.parse_query(URI(response.location).query)
    expect(parameters['email']).to eq(user.email)
    expect(user.sso_auth_token_purpose(parameters['sso_auth_token'])).to eq('microsoft_entra')
  end

  it 'rejects an identity from another tenant' do
    auth.extra.raw_info.tid = SecureRandom.uuid
    get :show
    expect(response).to redirect_to('/app/login?error=microsoft-entra-failed')
  end

  it 'never links or creates an account based on a matching email' do
    auth.extra.raw_info.oid = SecureRandom.uuid
    auth.info = { email: user.email }
    expect { get :show }.not_to change(User, :count)
    expect(response).to redirect_to('/app/login?error=microsoft-entra-failed')
  end

  it 'rejects a suspended account and a member removed from their last account' do
    account.suspended!
    get :show
    expect(response).to redirect_to('/app/login?error=microsoft-entra-failed')

    user.account_users.destroy_all
    get :show
    expect(response).to redirect_to('/app/login?error=microsoft-entra-failed')
  end

  it 'rejects an unconfirmed user' do
    user.update!(confirmed_at: nil)
    get :show
    expect(response).to redirect_to('/app/login?error=microsoft-entra-failed')
  end

  it 'requires the server-side provider result even if claims are submitted by the browser' do
    request.env.delete('omniauth.auth')
    get :show, params: claims
    expect(response).to redirect_to('/app/login?error=microsoft-entra-failed')
  end
end
