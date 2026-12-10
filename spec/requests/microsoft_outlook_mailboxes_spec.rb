require 'rails_helper'

RSpec.describe 'Outlook mailbox connections' do
  let(:account) { create(:account) }
  let(:admin) { create(:user, account: account, role: :administrator) }
  let(:tenant) { SecureRandom.uuid }
  let(:address) { 'support@example.org' }
  let(:delegate) { 'staff@example.org' }
  let(:imap) { instance_double(Net::IMAP, authenticate: true, examine: true, disconnect: true) }
  let(:endpoint) { "https://login.microsoftonline.com/#{tenant}/oauth2/v2.0/token" }
  let(:token_body) do
    { access_token: 'exchange-access', refresh_token: 'exchange-refresh', token_type: 'Bearer',
      id_token: JWT.encode({ email: delegate, name: 'Authorized staff' }, nil, 'none') }
  end

  around { |example| with_modified_env(MICROSOFT_ENTRA_TENANT_ID: tenant) { example.run } }

  before do
    allow(SafeMailServer::ImapClient).to receive(:new).with('outlook.office365.com', port: 993, ssl: true, open_timeout: 5).and_return(imap)
    stub_request(:post, endpoint).to_return(status: 200, body: token_body.to_json, headers: { 'Content-Type' => 'application/json' })
  end

  def start_connection(params)
    post "/api/v1/accounts/#{account.id}/microsoft/authorization", headers: admin.create_new_auth_token, params: params, as: :json
  end

  def authorization_state
    uri = URI(response.parsed_body.fetch('url'))
    expect(uri.path).to eq("/#{tenant}/oauth2/v2.0/authorize")
    Rack::Utils.parse_query(uri.query).fetch('state')
  end

  it 'opens the requested mailbox with the delegate token' do
    start_connection(shared_mailbox: 'Support@example.org')
    get microsoft_callback_url, params: { code: 'code', state: authorization_state, shared_mailbox: delegate }
    inbox = account.inboxes.sole
    expect(response).to redirect_to app_email_inbox_agents_url(account_id: account.id, inbox_id: inbox.id)
    expect(inbox.name).to eq address
    expect(inbox.channel).to have_attributes(email: address, imap_login: address, imap_enabled: true)
    expect(inbox.channel.provider_config).to include('shared_mailbox' => true, 'refresh_token' => 'exchange-refresh')
    expect(imap).to have_received(:authenticate).with('XOAUTH2', address, 'exchange-access')
    expect(imap).to have_received(:examine).with('INBOX')
  end

  it 'reconnects a shared inbox with the existing mailbox identity' do
    channel = create(:channel_email, :microsoft_email, account: account, email: address, provider_config: { shared_mailbox: true })
    inbox = channel.inbox
    start_connection(email: address)
    get microsoft_callback_url, params: { code: 'another-code', state: authorization_state }
    expect(response).to redirect_to app_email_inbox_settings_url(account_id: account.id, inbox_id: inbox.id)
    expect(account.inboxes.sole.id).to eq inbox.id
    expect(imap).to have_received(:authenticate).with('XOAUTH2', address, 'exchange-access')
  end

  it 'preserves the existing token when a delegate cannot open the shared mailbox' do
    channel = create(:channel_email, :microsoft_email, account: account, email: address,
                                                       provider_config: { shared_mailbox: true, access_token: 'old' })
    allow(imap).to receive(:examine).and_raise(IOError)
    start_connection(email: address)
    get microsoft_callback_url, params: { code: 'code', state: authorization_state }
    expect(response).to have_http_status(:unprocessable_entity)
    expect(response.body).to include('Full Access')
    expect(channel.reload.provider_config['access_token']).to eq 'old'
    expect(imap).to have_received(:disconnect)
  end

  it 'rejects a personal reconnect signed in as a different user' do
    channel = create(:channel_email, :microsoft_email, account: account, email: address)
    start_connection(email: address)
    expect { get microsoft_callback_url, params: { code: 'code', state: authorization_state } }.not_to change(Inbox, :count)
    expect(response).to have_http_status(:unprocessable_entity)
    expect(channel.reload.provider_config['access_token']).not_to eq 'exchange-access'
  end

  it 'rejects an invalid address and an inbox from another account' do
    start_connection(shared_mailbox: ['other@example.org'])
    expect(response).to have_http_status(:unprocessable_entity)
    create(:channel_email, :microsoft_email, email: address)
    start_connection(email: address)
    expect(response).to have_http_status(:not_found)
  end

  it 'rejects state returned to a different browser before exchanging a code' do
    start_connection(shared_mailbox: address)
    state = authorization_state
    reset!
    get microsoft_callback_url, params: { code: 'code', state: state }
    expect(response).to redirect_to('/')
    expect(account.inboxes.count).to eq 0
    expect(a_request(:post, endpoint)).not_to have_been_made
  end

  it 'refreshes a shared mailbox token at the tenant endpoint while keeping the mailbox selection' do
    channel = create(:channel_email, :microsoft_email, account: account, email: address, imap_login: address,
                                                       provider_config: { access_token: 'old', refresh_token: 'old-refresh', shared_mailbox: true })
    stub_request(:post, endpoint).with(body: hash_including(grant_type: 'refresh_token', refresh_token: 'old-refresh'))
                                 .to_return(status: 200, body: { access_token: 'new', refresh_token: 'new-refresh', expires_in: 3600 }.to_json,
                                            headers: { 'Content-Type' => 'application/json' })
    expect(Microsoft::RefreshOauthTokenService.new(channel: channel).access_token).to eq 'new'
    expect(channel.reload.provider_config).to include('refresh_token' => 'new-refresh', 'shared_mailbox' => true)
    expect(channel.imap_login).to eq address
  end
end
