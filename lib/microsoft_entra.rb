module MicrosoftEntra
  GUID = /[0-9a-f]{8}-(?:[0-9a-f]{4}-){3}[0-9a-f]{12}/i
  GUID_FORMAT = /\A#{GUID}\z/
  IDENTITY_FORMAT = %r{\A#{GUID}/#{GUID}\z}
  CALLBACK_PATH = '/omniauth/microsoft_entra/callback'.freeze

  def self.tenant_id
    ENV.fetch('MICROSOFT_ENTRA_TENANT_ID', '').downcase
  end

  def self.configured?
    tenant_id.match?(GUID_FORMAT) && ENV['MICROSOFT_ENTRA_CLIENT_ID'].present? && ENV['MICROSOFT_ENTRA_CLIENT_SECRET'].present?
  end

  def self.required?
    GlobalConfig.get_value('REQUIRE_MICROSOFT_SSO').to_s == 'true'
  end

  def self.user_for(auth)
    return unless configured? && auth&.provider == 'microsoft_entra'
    return if auth.dig('credentials', 'id_token').blank?

    claims = auth.extra.raw_info
    return unless claims['tid'].to_s.downcase == tenant_id && GUID_FORMAT.match?(claims['oid'])

    User.joins(:accounts).merge(Account.active).where.not(confirmed_at: nil)
        .find_by(microsoft_entra_identity: "#{tenant_id}/#{claims['oid'].downcase}")
  end
end
