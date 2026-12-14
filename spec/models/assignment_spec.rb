# frozen_string_literal: true

require "rails_helper"

RSpec.describe Assignment, type: :model do
  before do
    @primary_mentor = FactoryBot.create(:user)
    @group = FactoryBot.create(:group, primary_mentor: @primary_mentor)
  end

  describe "associations" do
    it { is_expected.to belong_to(:group) }
    it { is_expected.to have_many(:projects) }
  end

  describe "callbacks" do
    it "calls respective callbacks" do
      expect_any_instance_of(described_class).to receive(:send_new_assignment_mail)
      expect_any_instance_of(described_class).to receive(:send_update_mail)
      expect_any_instance_of(described_class).to receive(:set_deadline_job).twice
      assignment = FactoryBot.create(:assignment, group: @group)
      assignment.status = "open"
      assignment.save
    end
  end

  context "public methods" do
    before do
      user = FactoryBot.create(:user)
      FactoryBot.create(:group_member, group: @group, user: user)
      @assignment = FactoryBot.create(:assignment, group: @group, status: "open")
    end

    it "sends new assignment mail" do
      expect do
        @assignment.send_new_assignment_mail
      end.to have_enqueued_job.on_queue("mailers")
    end

    it "sends assignment update mail" do
      expect do
        @assignment.send_update_mail
      end.to have_enqueued_job.on_queue("mailers")
    end

    it "sets deadline submission job" do
      expect do
        @assignment.set_deadline_job
      end.to have_enqueued_job(AssignmentDeadlineSubmissionJob).on_queue("default")
    end

    describe "N+1 query prevention in notification callbacks" do
      before do
        2.times do
          FactoryBot.create(:group_member, group: @group, user: FactoryBot.create(:user))
        end
        @assignment.reload
      end

      def count_user_queries
        count = 0
        callback = lambda do |_name, _start, _finish, _id, payload|
          count += 1 if payload[:sql].include?('FROM "users"') && payload[:name] != "SCHEMA"
        end
        ActiveSupport::Notifications.subscribed(callback, "sql.active_record") { yield }
        count
      end

      it "eager loads users in notify_recipient without N+1 queries" do
        expect(count_user_queries { @assignment.notify_recipient }).to eq(1)
      end

      it "eager loads users in send_new_assignment_mail without N+1 queries" do
        expect(count_user_queries { @assignment.send_new_assignment_mail }).to eq(1)
      end

      it "eager loads users in send_update_mail without N+1 queries" do
        expect(count_user_queries { @assignment.send_update_mail }).to eq(1)
      end
    end

    describe "#project_order" do
      before do
        @projects = []

        3.times do
          @projects << FactoryBot.create(:project, assignment: @assignment,
                                                   author: FactoryBot.create(:user))
        end
      end

      it "gives sorted assignment projects" do
        expect(@assignment.project_order.map { |p| p.author.name })
          .to eq(@projects.map { |p| p.author.name }.sort)
      end
    end
  end
end
