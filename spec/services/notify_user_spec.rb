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
  
  it "returns a no_type result for a fork notification whose project is gone" do
    notification = NoticedNotification.create!(recipient: recipient,
                                               type: "ForkNotification",
                                               params: { project: nil })
    res = described_class.new(notification).call
    expect(res.success).to eq("false")
    expect(res.type).to eq("no_type")
  end

  it "returns a no_type result for an unknown notification type" do
    notification = NoticedNotification.create!(recipient: recipient,
                                               type: "UnknownNotification",
                                               params: {})
    res = described_class.new(notification).call
    expect(res.success).to eq("false")
    expect(res.type).to eq("no_type")
  end
end
