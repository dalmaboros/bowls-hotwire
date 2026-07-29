namespace :ticktick do
  desc "Seed the TickTick Today bowl"
  task seed_bowl: :environment do
    Bowl.find_or_create_by!(user: User.find_by!(email: ENV.fetch("BOWLS_OWNER_EMAIL")), source: "ticktick_today") do |bowl|
      bowl.name = "TickTick Today"
    end
  end
end
