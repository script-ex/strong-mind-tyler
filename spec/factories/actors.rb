FactoryBot.define do
  factory :actor do
    github_id { Faker::Number.number(digits: 8) }
    login { Faker::Internet.username(specifier: 3..20) }
    display_login { login }
    gravatar_id { Faker::Alphanumeric.alphanumeric(number: 10) }
    github_url { "https://api.github.com/users/#{login}" }
    avatar_url { Faker::Internet.url(host: 'avatars.githubusercontent.com') }
  end
end
