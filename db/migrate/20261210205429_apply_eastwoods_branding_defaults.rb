class ApplyEastwoodsBrandingDefaults < ActiveRecord::Migration[8.0]
  ICON = '/brand-assets/eastwoods-helpdesk.png'.freeze
  BRAND = 'Eastwoods Helpdesk'.freeze
  DEFAULTS = {
    'INSTALLATION_NAME' => ['Chatwoot', BRAND],
    'BRAND_NAME' => ['Chatwoot', BRAND],
    'LOGO_THUMBNAIL' => ['/brand-assets/logo_thumbnail.svg', ICON],
    'LOGO' => ['/brand-assets/logo.svg', ICON],
    'LOGO_DARK' => ['/brand-assets/logo_dark.svg', ICON]
  }.freeze

  def up
    DEFAULTS.each { |name, (old_value, new_value)| replace(name, old_value, new_value) }
  end

  def down
    DEFAULTS.each { |name, (old_value, new_value)| replace(name, new_value, old_value) }
  end

  private

  def replace(name, expected, replacement)
    config = InstallationConfig.find_by(name: name)
    config.update!(value: replacement) if config && config.value == expected
  end
end
