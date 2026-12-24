# frozen_string_literal: true

FactoryBot.define do
  factory :submission do
    association :contest
    project { association :project, :public }
    association :user

    trait :with_private_project do
      project { association :project, project_access_type: "Private" }
    end
  end
end
