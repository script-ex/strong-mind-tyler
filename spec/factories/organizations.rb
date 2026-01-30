FactoryBot.define do
  factory :organization do
    github_id { Faker::Number.number(digits: 8) }
    login { Faker::Company.name.gsub(/\s+/, '').downcase }
    github_url { "https://api.github.com/orgs/#{login}" }
    avatar_url { Faker::Internet.url(host: 'avatars.githubusercontent.com') }
  end
end
