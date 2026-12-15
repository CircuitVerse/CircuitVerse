# frozen_string_literal: true

class Editor::TrumbowygComponent < ViewComponent::Base
  def initialize(content:, aria_label: "Rich text editor")
    super()
    @content = content
    @aria_label = aria_label
  end
end
