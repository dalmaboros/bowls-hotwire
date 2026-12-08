require "rails_helper"

RSpec.describe Bowl do
  subject { build(:bowl) }

  describe "associations" do
    it { is_expected.to belong_to(:user) }
    it { is_expected.to have_many(:bowl_scraps) }
    it { is_expected.to have_many(:scraps).through(:bowl_scraps) }
    it { is_expected.to accept_nested_attributes_for(:bowl_scraps) }
  end

  describe "validations" do
    it { is_expected.to validate_presence_of(:name) }
    it { is_expected.to validate_uniqueness_of(:name).scoped_to(:user_id) }
    it { is_expected.to validate_length_of(:name).is_at_most(40) }
  end

  describe ".no_scraps" do
    let(:empty_bowl) { create(:bowl) }
    let(:filled_bowl) { create(:bowl_scrap).bowl }

    before { filled_bowl }

    it "returns only bowls without scraps" do
      expect(described_class.no_scraps).to contain_exactly(empty_bowl)
    end
  end

  describe "#scraps_attributes=" do
    let(:bowl) { create(:bowl) }
    let(:scraps_attributes) do
      { "0" => { description:, user_id: bowl.user_id, bowl_scraps_attributes: { "0" => { priority: nil } } } }
    end

    before do
      bowl.scraps_attributes = scraps_attributes
      bowl.save!
    end

    context "with a new description" do
      let(:description) { "Skateboard" }

      it "adds a new scrap to the bowl" do
        expect(bowl.scraps.pluck(:description)).to eq(["Skateboard"])
      end
    end

    context "with a description the user already has as a scrap" do
      let(:existing_scrap) { create(:scrap, user: bowl.user) }
      let(:description) { existing_scrap.description }

      it "adds the existing scrap instead of creating another" do
        expect(bowl.scraps).to contain_exactly(existing_scrap)
      end
    end

    context "with a blank description" do
      let(:description) { "" }

      it "adds nothing" do
        expect(bowl.scraps).to be_empty
      end
    end
  end
end
