FactoryBot.define do
  factory :repository do
    github_id { Faker::Number.number(digits: 8) }
    name { "#{Faker::Internet.username}/#{Faker::App.name.downcase.gsub(/\s+/, '-')}" }
    github_url { "https://api.github.com/repos/#{name}" }

    association :organization, factory: :organization
  end
end
