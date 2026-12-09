# frozen_string_literal: true

require "rails_helper"

RSpec.describe OrganizationFormComponent, type: :component do
  it "renders a hidden empty links sentinel outside the dynamic links container" do
    organization = build(:organization, links: ["https://circuitverse.org"])

    render_inline(described_class.new(organization: organization))

    expect(page).to have_css("input[type='hidden'][name='organization[links][]'][value='']", visible: :hidden)
    expect(page).to have_no_css(
      "#organizations-links-container input[type='hidden'][name='organization[links][]']",
      visible: :hidden
    )
  end
end
