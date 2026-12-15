# frozen_string_literal: true

require "rails_helper"

RSpec.describe NotifyUser do
  let(:recipient) { create(:user) }
  let(:contest)   { create(:contest) }

  it "maps ContestNotification" do
    notification = NoticedNotification.create!(recipient: recipient,
                                               type: "ContestNotification",
                                               params: { contest: contest })
    res = described_class.new(notification).call
    expect(res.success).to eq("true")
    expect(res.type).to eq("new_contest")
    expect(res.first_param).to eq(contest)
  end

  it "maps ContestWinnerNotification" do
    notification = NoticedNotification.create!(recipient: recipient,
                                               type: "ContestWinnerNotification",
                                               params: {})
    res = described_class.new(notification).call
    expect(res.success).to eq("true")
    expect(res.type).to eq("contest_winner")
  end

  it "returns resource_missing for ForkNotification when params cannot be resolved" do
    actor = create(:user)
    project = create(:project)
    notification = NoticedNotification.create!(recipient: recipient,
                                               type: "ForkNotification",
                                               params: { user: actor, project: project })

    actor.delete
    res = described_class.new(notification.reload).call

    expect(res.success).to eq("false")
    expect(res.type).to eq("resource_missing")
  end

  it "returns resource_missing for StarNotification without project" do
    notification = NoticedNotification.create!(recipient: recipient,
                                               type: "StarNotification",
                                               params: {})
    res = described_class.new(notification).call

    expect(res.success).to eq("false")
    expect(res.type).to eq("resource_missing")
  end

  it "returns resource_missing for NewAssignmentNotification without assignment" do
    notification = NoticedNotification.create!(recipient: recipient,
                                               type: "NewAssignmentNotification",
                                               params: {})
    res = described_class.new(notification).call

    expect(res.success).to eq("false")
    expect(res.type).to eq("resource_missing")
  end

  it "returns resource_missing for ContestNotification without contest" do
    notification = NoticedNotification.create!(recipient: recipient,
                                               type: "ContestNotification",
                                               params: {})
    res = described_class.new(notification).call

    expect(res.success).to eq("false")
    expect(res.type).to eq("resource_missing")
  end
end
