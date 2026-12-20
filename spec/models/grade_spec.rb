# frozen_string_literal: true

require "rails_helper"

RSpec.describe Grade, type: :model do
  before do
    @primary_mentor = FactoryBot.create(:user)
    @group = FactoryBot.create(:group, primary_mentor: @primary_mentor)
    @assignment = FactoryBot.create(:assignment, group: @group, grading_scale: :letter)
    @assignment_project = FactoryBot.create(:project, assignment: @assignment,
                                                      author: FactoryBot.create(:user))
  end

  describe "associations" do
    subject { grade }

    let(:grade) do
      FactoryBot.build(:grade, assignment: @assignment, project: @assignment_project, grader: @primary_mentor)
    end

    before do
      allow(grade).to receive(:assignment).and_return(@assignment)
    end

    it { is_expected.to belong_to(:project) }
    it { is_expected.to belong_to(:grader) }
  end

  describe "validations" do
    context "grading scale" do
      before do
        @grade = FactoryBot.build(:grade, project: @assignment_project, grader: @primary_mentor,
                                          grade: "A", assignment: @assignment)
      end

      context "letter grading scale" do
        it "validates grading scale" do
          expect(@grade).to be_valid
          @grade.grade = "199"
          expect(@grade).to be_invalid
          @grade.grade = "G"
          expect(@grade).to be_invalid
        end

        it "rejects multiline letter grades" do
          @grade.grade = "A\ninjected"
          expect(@grade).to be_invalid
          @grade.grade = "A\n"
          expect(@grade).to be_invalid
        end
      end

      context "percent grading scale" do
        before do
          assignment = FactoryBot.create(:assignment, group: @group, grading_scale: :percent)
          assignment_project = FactoryBot.create(:project, assignment: assignment,
                                                           author: FactoryBot.create(:user))
          @grade = FactoryBot.build(:grade, project: assignment_project, grader: @primary_mentor,
                                            grade: "98", assignment: assignment)
        end

        it "validates grading scale" do
          expect(@grade).to be_valid
          @grade.grade = "123"
          expect(@grade).to be_invalid
          @grade.grade = "-1"
          expect(@grade).to be_invalid
          @grade.grade = "A"
          expect(@grade).to be_invalid
        end

        it "rejects multiline percent grades" do
          @grade.grade = "50\nhello"
          expect(@grade).to be_invalid
          @grade.grade = "100\n"
          expect(@grade).to be_invalid
        end
      end

      context "no grading scale" do
        before do
          assignment = FactoryBot.create(:assignment, group: @group, grading_scale: :no_scale)
          assignment_project = FactoryBot.create(:project, assignment: assignment,
                                                           author: FactoryBot.create(:user))
          @grade = FactoryBot.build(:grade, project: assignment_project, grader: @primary_mentor,
                                            grade: "98", assignment: assignment)
        end

        it "invalidates all grades" do
          expect(@grade).to be_invalid
          @grade.grade = "A"
          expect(@grade).to be_invalid
          @grade.grade = "19"
          expect(@grade).to be_invalid
        end
      end

      context "custom grading scale" do
        before do
          assignment = FactoryBot.create(:assignment, group: @group, grading_scale: :custom)
          assignment_project = FactoryBot.create(:project, assignment: assignment,
                                                           author: FactoryBot.create(:user))
          @grade = FactoryBot.build(:grade, project: assignment_project, grader: @primary_mentor,
                                            grade: "98", assignment: assignment)
        end

        it "validates all grades" do
          expect(@grade).to be_valid
          @grade.grade = "123"
          expect(@grade).to be_valid
          @grade.grade = "-1"
          expect(@grade).to be_valid
          @grade.grade = "A-"
          expect(@grade).to be_valid
        end
      end
    end

    context "assignment and project" do
      before do
        @grade = FactoryBot.build(:grade, project: @assignment_project, grader: @primary_mentor,
                                          grade: "A", assignment: @assignment)
      end

      it "validates assignment and project relations" do
        expect(@grade).to be_valid
        @assignment_project.assignment = FactoryBot.create(:assignment, group: @group)
        @assignment_project.save
        expect(@grade).to be_invalid
      end
    end
  end
end
