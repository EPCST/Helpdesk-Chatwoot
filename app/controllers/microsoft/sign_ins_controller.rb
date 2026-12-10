class Microsoft::SignInsController < ApplicationController
  def show
    user = MicrosoftEntra.user_for(request.env['omniauth.auth'])
    if user
      redirect_to user.generate_sso_link(purpose: 'microsoft_entra')
    else
      failure
    end
  end

  def failure
    redirect_to '/app/login?error=microsoft-entra-failed'
  end
end
