# frozen_string_literal: true

require "rails_helper"

RSpec.describe CommentNotification, type: :model do
  subject(:notification) { described_class.with(comment: comment) }

  let(:comment) { instance_double(Comment, creator: instance_double(User, name: "Ada")) }

  it "builds the notification message" do
    expect(notification.message).to eq("New comment from Ada.")
  end

  it "handles a missing creator safely" do
    missing_creator_comment = instance_double(Comment, creator: nil)

    expect(described_class.with(comment: missing_creator_comment).message)
      .to eq("New comment from someone.")
  end

  it "uses the comment icon" do
    expect(notification.icon).to eq("far fa-comment")
  end
end
