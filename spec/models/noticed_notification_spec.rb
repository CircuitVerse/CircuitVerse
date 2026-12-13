# frozen_string_literal: true

require "rails_helper"

RSpec.describe NoticedNotification, type: :model do
  describe "params serialization" do
    it "stores params as a jsonb object rather than a JSON string" do
      user = FactoryBot.create(:user)
      notification = described_class.create!(recipient: user, type: "ContestNotification", params: { foo: "bar" })

      stored_type = described_class.connection.select_value(
        "SELECT jsonb_typeof(params) FROM noticed_notifications WHERE id = #{notification.id}"
      )
      expect(stored_type).to eq("object")
    end

    it "round-trips params as a hash with records" do
      user = FactoryBot.create(:user)
      project = FactoryBot.create(:project, author: user)
      notification = described_class.create!(
        recipient: user, type: "StarNotification", params: { user: user, project: project }
      )

      reloaded = described_class.find(notification.id)
      expect(reloaded.params).to be_a(Hash)
      expect(reloaded.params[:project]).to eq(project)
      expect { reloaded.to_notification.message }.not_to raise_error
    end
  end
end
