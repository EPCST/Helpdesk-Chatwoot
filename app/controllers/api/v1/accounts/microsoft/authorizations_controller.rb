class Api::V1::Accounts::Microsoft::AuthorizationsController < Api::V1::Accounts::OauthAuthorizationController
  SCOPE = 'offline_access https://outlook.office.com/IMAP.AccessAsUser.All https://outlook.office.com/SMTP.Send openid profile email'.freeze

  def create
    return render_could_not_create_error(I18n.t('outlook.invalid_shared_mailbox')) unless valid_mailbox_params?

    url = Microsoft::OutlookClient.build.auth_code.authorize_url(
      redirect_uri: "#{base_url}/microsoft/callback", scope: SCOPE, state: mailbox_state, prompt: 'select_account'
    )
    render json: { success: true, url: url }
  end

  private

  def valid_mailbox_params?
    fields = %i[email shared_mailbox].select { |key| params.key?(key) }
    return true if fields.empty?
    return false if fields.many?

    address = params[fields.first]
    address.is_a?(String) && address.bytesize <= 254 && URI::MailTo::EMAIL_REGEXP.match?(address)
  end

  def reconnecting_channel
    return unless params.key?(:email)

    Channel::Email.find_by!(account: Current.account, provider: 'microsoft', email: params[:email])
  end

  def mailbox_state
    return state unless params.key?(:shared_mailbox) || params.key?(:email)

    target = {
      account_id: Current.account.id, channel_id: reconnecting_channel&.id,
      shared_mailbox: params[:shared_mailbox]&.downcase, onboarding: state_purpose == 'onboarding'
    }
    session[:outlook_mailbox_nonce] ||= SecureRandom.urlsafe_base64(32)
    Microsoft::OutlookClient.mailbox_state_verifier.generate(target, purpose: session[:outlook_mailbox_nonce], expires_in: 15.minutes)
  end
end
