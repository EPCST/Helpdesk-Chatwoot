class AddMicrosoftEntraIdentityToUsers < ActiveRecord::Migration[8.0]
  def change
    add_column :users, :microsoft_entra_identity, :string
  end
end
