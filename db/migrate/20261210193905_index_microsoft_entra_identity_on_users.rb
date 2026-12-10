class IndexMicrosoftEntraIdentityOnUsers < ActiveRecord::Migration[8.0]
  disable_ddl_transaction!

  def change
    add_index :users, :microsoft_entra_identity, unique: true, algorithm: :concurrently
  end
end
