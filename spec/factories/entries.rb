FactoryBot.define do
  factory :entry do
    baby { Baby.current }
    user
    kind { "nurse" }
    occurred_at { Time.current }
  end
end
