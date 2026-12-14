# frozen_string_literal: true

require "rails_helper"

RSpec.describe AssignmentDeadlineSubmissionJob, type: :job do
  before do
    @primary_mentor = FactoryBot.create(:user)
    @group = FactoryBot.create(:group, primary_mentor: @primary_mentor)
    @assignment = FactoryBot.create(:assignment, group: @group)
  end

  describe "#perform" do
    it "when the assignment is nil" do
      expect(described_class.perform_now(nil)).to be_nil
    end

    it "when the assignment is closed" do
      @assignment.status = "closed"
      expect(described_class.perform_now(@assignment.id)).to be_nil
    end

    describe "when the assignment is open" do
      it "if deadline has not passed, don't close" do
        @assignment.status = "open"
        @assignment.deadline = Time.zone.now + 20
        @assignment.save!
        expect(described_class.perform_now(@assignment.id)).to be_nil
        @assignment.reload
        expect(@assignment.status).to eq("open")
      end

      it "if deadline has passed close assignment" do
        @assignment.status = "open"
        @assignment.deadline = Time.zone.now - 10
        @assignment.save!
        expect(described_class.perform_now(@assignment.id)).to be_truthy
        @assignment.reload
        expect(@assignment.status).to eq("closed")
      end

      it "submits remaining projects and closes assignment if one project fork fails" do
        @assignment.update!(status: "open", deadline: Time.zone.now - 10)
        failing_project = FactoryBot.create(
          :project, assignment: @assignment, author: FactoryBot.create(:user), project_submission: false
        )
        passing_project = FactoryBot.create(
          :project, assignment: @assignment, author: FactoryBot.create(:user), project_submission: false
        )

        allow(Rails.logger).to receive(:error)
        allow_any_instance_of(Project).to receive(:fork).and_wrap_original do |method, *args|
          raise StandardError, "fork failed" if method.receiver.id == failing_project.id

          method.call(*args)
        end

        described_class.perform_now(@assignment.id)

        expect(@assignment.reload.status).to eq("closed")
        expect(failing_project.reload.assignment_id).to eq(@assignment.id)
        expect(passing_project.reload.assignment_id).to be_nil
        expect(Project.exists?(assignment_id: @assignment.id, author_id: passing_project.author_id,
                               project_submission: true)).to be(true)
        expect(Rails.logger).to have_received(:error)
          .with(/Failed to submit project #{failing_project.id} for assignment #{@assignment.id}/)
      end
    end
  end
end
