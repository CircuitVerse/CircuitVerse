# frozen_string_literal: true

require "rails_helper"

RSpec.describe "Contests#show query count", type: :request do
  let(:viewer) { create(:user) }
  let(:contest) { create(:contest, status: :live, deadline: 2.days.from_now) }

  def create_submission(contest:, user:, label:, with_preview: true)
    project = create(:project, author: user)
    if with_preview
      project.circuit_preview.attach(
        io: StringIO.new("png-#{label}"),
        filename: "preview-#{label}.png",
        content_type: "image/png"
      )
    end
    create(:submission, contest: contest, project: project, user: user)
  end

  def count_select_queries_by_table(&)
    queries = []
    callback = lambda do |_name, _start, _finish, _id, payload|
      next if payload[:name] == "SCHEMA" || payload[:cached]
      next unless payload[:sql].start_with?("SELECT ")

      queries << payload[:sql]
    end

    ActiveSupport::Notifications.subscribed(callback, "sql.active_record", &)

    tables = %w[projects active_storage_attachments active_storage_blobs users]
    tables.index_with do |table|
      queries.count { |sql| sql.match?(/FROM "#{table}"(?:\s|$)/) }
    end
  end

  def button_counts(html)
    doc = Nokogiri::HTML(html)
    {
      withdraw: doc.css(".withdraw-button").size,
      vote: doc.css(".vote-button").size
    }
  end

  context "when signed in on a live contest" do
    it "keeps project, attachment, blob, and author queries constant as submissions grow" do
      submissions = [
        create_submission(contest: contest, user: viewer, label: "viewer"),
        create_submission(contest: contest, user: create(:user), label: "1")
      ]

      sign_in viewer
      counts_with_two_cards = count_select_queries_by_table do
        get contest_path(contest)
      end

      4.times do |i|
        submissions << create_submission(contest: contest, user: create(:user), label: "extra-#{i}")
      end

      sign_in viewer
      counts_with_six_cards = count_select_queries_by_table do
        get contest_path(contest)
      end

      expect(response).to have_http_status(:ok)
      expect(response.body).to include(*submissions.map { |s| s.project.name.truncate(25) })
      expect(button_counts(response.body)).to eq(withdraw: 1, vote: 5)
      expect(counts_with_six_cards).to eq(counts_with_two_cards)
      expect(counts_with_two_cards.values).to all(be_positive)
    end

    it "handles mixed submissions with and without circuit previews without N+1 queries" do
      create_submission(contest: contest, user: create(:user), label: "with-1", with_preview: true)
      create_submission(contest: contest, user: create(:user), label: "without-1", with_preview: false)

      sign_in viewer
      counts_with_two = count_select_queries_by_table { get contest_path(contest) }
      expect(response).to have_http_status(:ok)

      2.times do |i|
        create_submission(contest: contest, user: create(:user), label: "with-extra-#{i}", with_preview: true)
        create_submission(contest: contest, user: create(:user), label: "without-extra-#{i}", with_preview: false)
      end

      sign_in viewer
      counts_with_six = count_select_queries_by_table { get contest_path(contest) }
      expect(response).to have_http_status(:ok)

      expect(button_counts(response.body)).to eq(withdraw: 0, vote: 6)
      expect(counts_with_six).to eq(counts_with_two)
      expect(counts_with_two.values).to all(be_positive)
    end
  end

  context "when signed out on a live contest" do
    it "keeps queries constant and skips preloading project authors" do
      create_submission(contest: contest, user: create(:user), label: "guest-1")

      counts_with_one = count_select_queries_by_table { get contest_path(contest) }
      expect(response).to have_http_status(:ok)

      4.times do |i|
        create_submission(contest: contest, user: create(:user), label: "guest-extra-#{i}")
      end

      counts_with_five = count_select_queries_by_table { get contest_path(contest) }
      expect(response).to have_http_status(:ok)

      expect(button_counts(response.body)).to eq(withdraw: 0, vote: 0)
      expect(counts_with_five).to eq(counts_with_one).and include(
        "projects" => be_positive,
        "users" => be <= 1
      )
    end
  end

  context "when signed in on a completed contest" do
    let(:completed_contest) { create(:contest, status: :completed) }

    it "keeps queries constant and skips preloading project authors" do
      create_submission(contest: completed_contest, user: create(:user), label: "done-1")

      sign_in viewer
      counts_with_one = count_select_queries_by_table { get contest_path(completed_contest) }
      expect(response).to have_http_status(:ok)

      4.times do |i|
        create_submission(contest: completed_contest, user: create(:user), label: "done-extra-#{i}")
      end

      sign_in viewer
      counts_with_five = count_select_queries_by_table { get contest_path(completed_contest) }
      expect(response).to have_http_status(:ok)

      expect(button_counts(response.body)).to eq(withdraw: 0, vote: 0)
      expect(counts_with_five).to eq(counts_with_one).and include(
        "projects" => be_positive,
        "users" => be <= 1
      )
    end
  end
end
