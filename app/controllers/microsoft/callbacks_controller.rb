class Microsoft::CallbacksController < OauthCallbackController
  private

  def account_from_signed_id
    verifier = Microsoft::OutlookClient.mailbox_state_verifier
    target = verifier.verified(params[:state], purpose: session[:outlook_mailbox_nonce])&.with_indifferent_access
    return super unless target

    account = Account.find(target.fetch(:account_id))
    @return_to = 'onboarding' if target[:onboarding]
    @shared_mailbox = target[:shared_mailbox]
    if target[:channel_id]
      @reconnecting = Channel::Email.where(account: account, provider: 'microsoft').find(target[:channel_id])
      @shared_mailbox = @reconnecting.email if @reconnecting.provider_config['shared_mailbox']
    end
    account
  end

  def find_or_create_inbox
    if @shared_mailbox
      Microsoft::SharedMailbox.verify_access!(@shared_mailbox, parsed_body.fetch('access_token'))
    elsif @reconnecting && !@reconnecting.email.casecmp?(users_data.fetch('email'))
      raise ArgumentError, 'The Microsoft account does not match the inbox being reconnected'
    end
    Channel::Email.transaction { super }
  end

  def find_channel_by_email
    @reconnecting || super
  end

  def mailbox_email
    @shared_mailbox || super
  end

  def inbox_name
    @shared_mailbox || super
  end

  def oauth_config
    config = super
    config[:shared_mailbox] = true if @shared_mailbox
    config
  end

  def oauth_client
    Microsoft::OutlookClient.build
  end

  def provider_name
    'microsoft'
  end

  def imap_address
    Microsoft::SharedMailbox::HOST
  end

  def imap_login_identity
    @shared_mailbox || users_data['preferred_username'] || users_data['upn'] || super
  end

  def handle_oauth_error
    return super unless @account && (@shared_mailbox || @reconnecting)

    @retry_path = if @reconnecting
                    app_email_inbox_settings_path(account_id: @account.id, inbox_id: @reconnecting.inbox.id)
                  else
                    app_new_microsoft_inbox_path(account_id: @account.id)
                  end
    render :connection_error, status: :unprocessable_entity
  end
end
