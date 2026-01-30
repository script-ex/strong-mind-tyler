FactoryBot.define do
  factory :push_event do
    github_id { Faker::Number.number(digits: 10).to_s }
    push_id { Faker::Number.number(digits: 8) }
    ref { "refs/heads/#{Faker::Lorem.word}" }
    head { Faker::Crypto.sha1 }
    raw_payload { { 'type' => 'PushEvent', 'public' => true } }
    event_created_at { Faker::Time.backward(days: 30) }

    association :actor
    association :repository
    association :organization, factory: :organization

    # Set the 'before' field in a block to avoid conflicts
    after(:build) do |event|
      event.before = Faker::Crypto.sha1
    end
  end
end
