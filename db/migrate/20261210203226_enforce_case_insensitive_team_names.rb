class EnforceCaseInsensitiveTeamNames < ActiveRecord::Migration[8.0]
  disable_ddl_transaction!

  def change
    add_index :teams, 'account_id, lower(name)', name: 'index_teams_on_account_id_and_lower_name', unique: true, algorithm: :concurrently
  end
end
