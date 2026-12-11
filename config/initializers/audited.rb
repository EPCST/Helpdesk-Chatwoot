# configuration related audited gem : https://github.com/collectiveidea/audited

return unless Gem.loaded_specs.key?('audited')

Audited.config do |config|
  config.audit_class = 'Enterprise::AuditLog'
end
