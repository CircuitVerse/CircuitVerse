# frozen_string_literal: true

class ContestScheduler
  def self.call(contest)
    return if contest.completed?
    return if contest.deadline.blank?

    run_at = [contest.deadline, Time.current].max
    ContestDeadlineJob.set(wait_until: run_at).perform_later(contest.id)
  end
end
