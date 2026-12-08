require "rails_helper"

RSpec.describe Scrap do
  subject { build(:scrap) }

  describe "associations" do
    it { is_expected.to belong_to(:user) }
    it { is_expected.to have_many(:bowl_scraps) }
    it { is_expected.to have_many(:bowls).through(:bowl_scraps) }
    it { is_expected.to accept_nested_attributes_for(:bowl_scraps) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:description) }
    it { is_expected.to validate_uniqueness_of(:description).scoped_to(:user_id) }
    it { is_expected.to validate_length_of(:description).is_at_most(140) }
  end

  describe ".no_bowls" do
    let(:loose_scrap) { create(:scrap) }
    let(:bowled_scrap) { create(:bowl_scrap).scrap }

    before { bowled_scrap }

    it "returns only scraps without bowls" do
      expect(described_class.no_bowls).to contain_exactly(loose_scrap)
    end
  end

  describe "#bowls_attributes=" do
    let(:scrap) { create(:scrap) }
    let(:bowls_attributes) do
      { "0" => { name:, user_id: scrap.user_id, bowl_scraps_attributes: { "0" => { priority: nil } } } }
    end

    before do
      scrap.bowls_attributes = bowls_attributes
      scrap.save!
    end

    context "with a new bowl name" do
      let(:name) { "Chill" }

      it "puts the scrap in a new bowl" do
        expect(scrap.bowls.pluck(:name)).to eq(["Chill"])
      end
    end

    context "with the name of a bowl the user already has" do
      let(:existing_bowl) { create(:bowl, user: scrap.user) }
      let(:name) { existing_bowl.name }

      it "puts the scrap in the existing bowl instead of creating another" do
        expect(scrap.bowls).to contain_exactly(existing_bowl)
      end
    end

    context "with a blank name" do
      let(:name) { "" }

      it "adds no bowl" do
        expect(scrap.bowls).to be_empty
      end
    end
  end
end
