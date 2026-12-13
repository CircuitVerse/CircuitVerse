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

  describe ".to_csv" do
    before do
      @student = @assignment_project.author
      FactoryBot.create(:group_member, user: @student, group: @group)
    end

    it "prefixes cells starting with formula trigger characters with a single quote" do
      @student.update!(name: '=HYPERLINK("http://example.com","click")')
      custom_assignment = FactoryBot.create(:assignment, group: @group, grading_scale: :custom)
      custom_project = FactoryBot.create(:project, assignment: custom_assignment, author: @student)
      FactoryBot.create(
        :grade,
        project: custom_project,
        grader: @primary_mentor,
        assignment: custom_assignment,
        grade: "+100",
        remarks: "-cmd|'/C calc'!A0"
      )

      rows = CSV.parse(described_class.to_csv(custom_assignment.id), headers: true)

      expect(rows[0]["name"]).to eq(%q('=HYPERLINK("http://example.com","click")))
      expect(rows[0]["grade"]).to eq("'+100")
      expect(rows[0]["remarks"]).to eq("'-cmd|'/C calc'!A0")
    end

    it "neutralizes @, tab, and carriage return prefixes and unescapes HTML entities" do
      custom_assignment = FactoryBot.create(:assignment, group: @group, grading_scale: :custom)
      custom_project = FactoryBot.create(:project, assignment: custom_assignment, author: @student)
      FactoryBot.create(
        :grade,
        project: custom_project,
        grader: @primary_mentor,
        assignment: custom_assignment,
        grade: "\t=1+1",
        remarks: "\r=2+2"
      )
      @student.update!(name: "@SUM(1+1)")

      rows = CSV.parse(described_class.to_csv(custom_assignment.id), headers: true)

      expect(rows[0]["name"]).to eq("'@SUM(1+1)")
      expect(rows[0]["grade"]).to eq("'\t=1+1")
      expect(rows[0]["remarks"]).to eq("'\r=2+2")
    end

    it "unescapes HTML entities in plain-text remarks" do
      FactoryBot.create(
        :grade,
        project: @assignment_project,
        grader: @primary_mentor,
        assignment: @assignment,
        grade: "A",
        remarks: "a &lt; b"
      )

      rows = CSV.parse(described_class.to_csv(@assignment.id), headers: true)

      expect(rows[0]["grade"]).to eq("A")
      expect(rows[0]["remarks"]).to eq("a < b")
    end
  end
end
