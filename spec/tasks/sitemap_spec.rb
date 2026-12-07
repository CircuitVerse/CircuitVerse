# frozen_string_literal: true

require "rails_helper"
require "tmpdir"

RSpec.describe SitemapGenerator::Sitemap do
  let(:user_with_public_projects) do
    FactoryBot.create(:user, current_sign_in_at: 1.day.ago)
  end

  let(:user_with_only_private_projects) do
    FactoryBot.create(:user, current_sign_in_at: 1.day.ago)
  end

  let(:user_without_projects) do
    FactoryBot.create(:user, current_sign_in_at: 2.days.ago)
  end

  let(:latest_public_project) do
    FactoryBot.create(
      :project,
      author: user_with_public_projects,
      project_access_type: "Public",
      updated_at: 2.days.ago
    )
  end

  before do
    user_with_public_projects
    user_with_only_private_projects
    user_without_projects

    FactoryBot.create(
      :project,
      author: user_with_public_projects,
      project_access_type: "Public",
      updated_at: 5.days.ago
    )

    latest_public_project

    FactoryBot.create(
      :project,
      author: user_with_public_projects,
      project_access_type: "Private",
      updated_at: 1.hour.ago
    )

    FactoryBot.create(
      :project,
      author: user_with_only_private_projects,
      project_access_type: "Private",
      updated_at: 1.hour.ago
    )
  end

  it "generates correct lastmod values for public project listings", :aggregate_failures do
    Dir.mktmpdir("sitemap-spec") do |temp_dir|
      allow(described_class).to receive(:create).and_wrap_original do |original, &block|
        original.call(
          {
            public_path: temp_dir,
            compress: false,
            create_index: false
          },
          &block
        )
      end

      aggregate_query_count = 0

      subscriber = lambda do |_name, _start, _finish, _id, payload|
        sql = payload[:sql]

        if sql.include?('MAX("projects"."updated_at")') &&
           sql.include?('GROUP BY "projects"."author_id"')
          aggregate_query_count += 1
        end
      end

      ActiveSupport::Notifications.subscribed(subscriber, "sql.active_record") do
        ActiveRecord::Base.uncached do
          load Rails.root.join("config/sitemap.rb")
        end
      end

      expect(aggregate_query_count).to eq(1)

      sitemap_file = File.join(temp_dir, "sitemap.xml")
      expect(File).to exist(sitemap_file)

      xml = Nokogiri::XML(File.read(sitemap_file))

      public_listing = xml.at_xpath(
        "//xmlns:url[xmlns:loc='https://circuitverse.org/users/#{user_with_public_projects.id}']"
      )

      private_listing = xml.at_xpath(
        "//xmlns:url[xmlns:loc='https://circuitverse.org/users/#{user_with_only_private_projects.id}']"
      )

      empty_listing = xml.at_xpath(
        "//xmlns:url[xmlns:loc='https://circuitverse.org/users/#{user_without_projects.id}']"
      )

      expect(public_listing).not_to be_nil
      expect(private_listing).not_to be_nil
      expect(empty_listing).not_to be_nil

      lastmod_element = public_listing&.at_xpath("xmlns:lastmod")
      expect(lastmod_element).not_to be_nil

      actual_lastmod = Time.iso8601(lastmod_element.text)
      expect(actual_lastmod.to_i).to eq(latest_public_project.reload.updated_at.to_i)

      expect(private_listing&.at_xpath("xmlns:lastmod")).to be_nil
      expect(empty_listing&.at_xpath("xmlns:lastmod")).to be_nil

      project_path = Rails.application.routes.url_helpers.user_project_path(
        user_with_public_projects,
        latest_public_project
      )

      individual_project = xml.at_xpath(
        "//xmlns:url[xmlns:loc='https://circuitverse.org#{project_path}']"
      )

      expect(individual_project).not_to be_nil

      project_lastmod_element = individual_project&.at_xpath("xmlns:lastmod")
      expect(project_lastmod_element).not_to be_nil

      project_lastmod = Time.iso8601(project_lastmod_element.text)
      expect(project_lastmod.to_i).to eq(latest_public_project.reload.updated_at.to_i)
    end
  end
end
