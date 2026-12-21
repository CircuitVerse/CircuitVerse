# frozen_string_literal: true

require "rails_helper"

RSpec.describe ContestScheduler, type: :job do
  include ActiveSupport::Testing::TimeHelpers

  it "schedules the job at the exact deadline even with a fractional second remaining" do
    freeze_time do
      contest = build_stubbed(:contest, deadline: 0.5.seconds.from_now)

      expect { described_class.call(contest) }
        .to have_enqueued_job(ContestDeadlineJob).with(contest.id).at(contest.deadline)
    end
  end

  it "schedules an overdue contest immediately" do
    freeze_time do
      contest = build_stubbed(:contest, deadline: 1.minute.ago)

      expect { described_class.call(contest) }
        .to have_enqueued_job(ContestDeadlineJob).with(contest.id).at(Time.current)
    end
  end
end
