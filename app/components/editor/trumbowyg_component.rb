# frozen_string_literal: true

class Editor::TrumbowygComponent < ViewComponent::Base
  def initialize(content:)
    super()
    @content = content
  end
end
