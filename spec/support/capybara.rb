require "capybara/rspec"
require "capybara/cuprite"

RSpec.configure do |config|
  config.include Capybara::RSpecMatchers, type: :request
  config.before(:each, type: :system) { driven_by :rack_test }
  config.before(:each, type: :system, js: true) do
    driven_by :cuprite, options: { headless: ENV["HEADLESS"] != "false" }
  end
end
