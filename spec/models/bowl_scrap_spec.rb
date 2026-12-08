require "rails_helper"

RSpec.describe BowlScrap do
  subject { create(:bowl_scrap) }

  describe "associations" do
    it { is_expected.to belong_to(:bowl) }
    it { is_expected.to belong_to(:scrap) }
  end

  describe "validations" do
    it { is_expected.to validate_numericality_of(:priority).is_greater_than(0).is_less_than(4).allow_nil }
    it { is_expected.to validate_uniqueness_of(:bowl_id).scoped_to(:scrap_id) }
  end
end
