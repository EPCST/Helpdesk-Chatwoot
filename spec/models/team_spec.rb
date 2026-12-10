require 'rails_helper'

RSpec.describe Team do
  describe 'associations' do
    it { is_expected.to belong_to(:account) }
    it { is_expected.to have_many(:conversations) }
    it { is_expected.to have_many(:team_members) }
  end

  describe 'name normalization' do
    let(:account) { create(:account) }

    it 'preserves the given casing, including acronyms' do
      team = create(:team, account: account, name: 'iOS QA desk')
      expect(team.reload.name).to eq('iOS QA desk')
    end

    it 'strips control characters and surrounding whitespace' do
      team = create(:team, account: account, name: "  Sales\n")
      expect(team.reload.name).to eq('Sales')
    end

    it 'removes control characters embedded within the name' do
      team = create(:team, account: account, name: "su\npport")
      expect(team.name).to eq('support')
    end

    it 'allows a case-only rename of an existing lowercase team' do
      team = create(:team, account: account, name: 'api support')
      team.update!(name: 'API Support')
      expect(team.reload.name).to eq('API Support')
    end

    it 'rejects case variants in the same account and permits them in another account' do
      create(:team, account: account, name: 'iOS QA')
      duplicate = build(:team, account: account, name: 'ios qa')
      expect(duplicate).not_to be_valid
      expect(duplicate.errors.of_kind?(:name, :taken)).to be(true)
      expect(build(:team, name: 'ios qa', account: create(:account))).to be_valid
    end

    it 'enforces case-insensitive uniqueness for writes that bypass validation' do
      create(:team, account: account, name: 'Support')
      duplicate = build(:team, account: account, name: 'SUPPORT')
      expect { described_class.transaction(requires_new: true) { duplicate.save!(validate: false) } }.to raise_error(ActiveRecord::RecordNotUnique)
    end

    it 'is invalid when the name reduces to blank after sanitization' do
      team = build(:team, account: account, name: "\t\n  ")
      expect(team).not_to be_valid
      expect(team.errors[:name]).to include(I18n.t('errors.validations.presence'))
    end
  end

  describe '#add_members' do
    let(:team) { FactoryBot.create(:team) }

    before do
      allow(Rails.configuration.dispatcher).to receive(:dispatch)
    end

    it 'handles adds all members and resets cache keys' do
      users = FactoryBot.create_list(:user, 3)
      team.add_members(users.map(&:id))
      expect(team.reload.team_members.size).to eq(3)

      expect(Rails.configuration.dispatcher).to have_received(:dispatch).at_least(:once)
                                                                        .with(
                                                                          'account.cache_invalidated',
                                                                          kind_of(Time),
                                                                          account: team.account,
                                                                          cache_keys: team.account.cache_keys
                                                                        )
    end

    it 'does not reset cache keys when no user ids are given' do
      expect(team.account).not_to receive(:update_cache_key)

      team.add_members([])
    end

    it 'does not reset cache keys when users are already members' do
      users = FactoryBot.create_list(:user, 2)
      team.add_members(users.map(&:id))

      expect(team.account).not_to receive(:update_cache_key)

      team.add_members(users.map(&:id))
      expect(team.reload.team_members.size).to eq(2)
    end
  end

  describe '#remove_members' do
    let(:team) { FactoryBot.create(:team) }
    let(:users) { FactoryBot.create_list(:user, 3) }

    before do
      team.add_members(users.map(&:id))
      allow(Rails.configuration.dispatcher).to receive(:dispatch)
    end

    it 'removes the members and resets cache keys' do
      expect(team.reload.team_members.size).to eq(3)

      team.remove_members(users.map(&:id))
      expect(team.reload.team_members.size).to eq(0)

      expect(Rails.configuration.dispatcher).to have_received(:dispatch).at_least(:once)
                                                                        .with(
                                                                          'account.cache_invalidated',
                                                                          kind_of(Time),
                                                                          account: team.account,
                                                                          cache_keys: team.account.cache_keys
                                                                        )
    end

    it 'does not reset cache keys when no user ids are given' do
      expect(team.account).not_to receive(:update_cache_key)

      team.remove_members([])
      expect(team.reload.team_members.size).to eq(3)
    end

    it 'does not reset cache keys when users are not members' do
      non_members = FactoryBot.create_list(:user, 2)
      expect(team.account).not_to receive(:update_cache_key)

      team.remove_members(non_members.map(&:id))
      expect(team.reload.team_members.size).to eq(3)
    end
  end
end
