FactoryBot.define do
  factory :scrap do
    user
    sequence(:description) { |n| "Scrap #{n}" }
  end
end
