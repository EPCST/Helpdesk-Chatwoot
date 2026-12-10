class RemoveCaseSensitiveTeamNameIndex < ActiveRecord::Migration[8.0]
  disable_ddl_transaction!

  def change
    remove_index :teams, [:name, :account_id], name: 'index_teams_on_name_and_account_id', unique: true, algorithm: :concurrently
  end
end
