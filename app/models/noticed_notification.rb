# frozen_string_literal: true

class NoticedNotification < ApplicationRecord
  include Noticed::Model

  # `params` is a jsonb column. Noticed::Model picks its coder at class load
  # time and silently falls back to Noticed::TextCoder (which stores params as
  # a JSON *string*) when the table/database is unavailable during boot.
  # Pin the jsonb coder so every process serializes params identically.
  serialize :params, coder: Noticed::Coder

  belongs_to :recipient, polymorphic: true
end
