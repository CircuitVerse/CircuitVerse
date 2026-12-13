# frozen_string_literal: true

require "rails_helper"

RSpec.describe Paginator::PaginatorComponent, type: :component do
  it "renders enabled previous and next links when both paths are given" do
    render_inline(described_class.new(previous_path: "/explore?before=1", next_path: "/explore?after=2"))

    expect(page).to have_css("div.container.pagination-cont ul.pagination.justify-content-center")
    expect(page).to have_link("Previous", href: "/explore?before=1", class: "page-link")
    expect(page).to have_link("Next", href: "/explore?after=2", class: "page-link")
    expect(page).to have_css("li.page-item", count: 2)
    expect(page).to have_no_css("li.page-item.disabled")
  end

  it "disables previous when there is no previous page" do
    render_inline(described_class.new(previous_path: nil, next_path: "/explore?after=2"))

    expect(page).to have_css("li.page-item.disabled", count: 1)
    expect(page).to have_css("li.page-item.disabled span.page-link", text: "Previous")
    expect(page).to have_no_link("Previous")
    expect(page).to have_link("Next", href: "/explore?after=2")
  end

  it "disables next when there is no next page" do
    render_inline(described_class.new(previous_path: "/explore?before=1", next_path: nil))

    expect(page).to have_css("li.page-item.disabled span.page-link", text: "Next")
    expect(page).to have_no_link("Next")
    expect(page).to have_link("Previous", href: "/explore?before=1")
  end

  it "disables both when there is nothing to page to" do
    render_inline(described_class.new(previous_path: nil, next_path: nil))

    expect(page).to have_css("li.page-item.disabled", count: 2)
    expect(page).to have_no_link("Previous")
    expect(page).to have_no_link("Next")
  end

  it "accepts a custom container class" do
    render_inline(described_class.new(previous_path: "/a", next_path: "/b", container_class: "org-index-pagination mt-4"))

    expect(page).to have_css("div.org-index-pagination.mt-4 ul.pagination.justify-content-center")
  end
end
