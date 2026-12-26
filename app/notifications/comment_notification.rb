# frozen_string_literal: true

class CommentNotification < Noticed::Base
  deliver_by :database, association: :noticed_notifications

  def message
    comment = params[:comment]
    creator = comment.respond_to?(:creator) ? comment.creator : nil
    creator_name = (creator.respond_to?(:name) && creator.name.presence) || "someone"
    "New comment from #{creator_name}."
  end

  def icon
    "far fa-comment"
  end
end
