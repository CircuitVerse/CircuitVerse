# frozen_string_literal: true

require "rails_helper"

RSpec.describe Editor::TrumbowygComponent, type: :component do
  it "renders the editor with its initial content" do
    render_inline(described_class.new(content: "<p>Announcement</p>"))

    expect(page).to have_css("textarea#trumbowyg", text: "<p>Announcement</p>")
  end

  it "renders the Trumbowyg initialization and HTML cleanup script" do
    render_inline(described_class.new(content: ""))

    expect(page.native.to_html).to include(".trumbowyg({", "cleanHtml", "<br>")
  end
end
