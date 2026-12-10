module MicrosoftSignInPolicy
  private

  def require_microsoft_sign_in
    message = I18n.t('messages.microsoft_sign_in_required')
    render json: { error: message, errors: [message], redirect_url: '/app/login' }, status: :forbidden
  end
end
