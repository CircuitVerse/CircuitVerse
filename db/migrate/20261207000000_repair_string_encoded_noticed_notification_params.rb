# frozen_string_literal: true

# Rows written while Noticed fell back to its TextCoder have their params stored
# as a JSON-encoded string inside the jsonb column. Decode them back into
# jsonb objects so Noticed::Coder can deserialize them.
class RepairStringEncodedNoticedNotificationParams < ActiveRecord::Migration[8.1]
  def up
    execute <<~SQL.squish
      UPDATE noticed_notifications
      SET params = (params #>> '{}')::jsonb
      WHERE jsonb_typeof(params) = 'string'
    SQL
  end

  def down
    raise ActiveRecord::IrreversibleMigration
  end
end
