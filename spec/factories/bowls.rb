FactoryBot.define do
  factory :bowl do
    user
    sequence(:name) { |n| "Bowl #{n}" }
  end
end
