require 'rails_helper'

RSpec.describe Seeders::AccountSeeder do
  it 'assigns members to the seeded teams regardless of the case of their names in the seed file' do
    account = create(:account)
    seeder = described_class.new(account: account)
    seeder.seed_teams
    seeder.set_up_users

    team_names = account.users.find_by!(email: 'michael_scott@paperlayer.test').teams.pluck(:name)
    expect(team_names).to contain_exactly('💰 Sales', '💼 Management', '👩‍💼 Administration', '🚛 Warehouse')
  end
end
