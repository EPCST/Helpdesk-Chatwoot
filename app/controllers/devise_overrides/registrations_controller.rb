class DeviseOverrides::RegistrationsController < DeviseTokenAuth::RegistrationsController
  include MicrosoftSignInPolicy

  before_action :require_microsoft_sign_in, only: [:new, :create], if: -> { MicrosoftEntra.required? }
end
