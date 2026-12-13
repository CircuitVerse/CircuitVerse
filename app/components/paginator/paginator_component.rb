# frozen_string_literal: true

module Paginator
  # Renders a Bootstrap pagination control for cursor (before/after) based
  # listings, such as the Explore page and the tag listing.
  #
  # The markup is identical to what the pages rendered inline before, so this
  # migration introduces no visual change.
  #
  #   <%= render(Paginator::PaginatorComponent.new(
  #         previous_path: ("/explore?section=recent&before=#{@recent_prev_cursor}#recent" if @has_prev_recent),
  #         next_path: ("/explore?section=recent&after=#{@recent_next_cursor}#recent" if @has_next_recent)
  #       )) %>
  class PaginatorComponent < ViewComponent::Base
    def initialize(previous_path: nil, next_path: nil, container_class: "container pagination-cont")
      super()
      @previous_path = previous_path
      @next_path = next_path
      @container_class = container_class
    end

    private

      attr_reader :previous_path, :next_path, :container_class

      def previous_label
        helpers.t("pagination.previous", default: "Previous")
      end

      def next_label
        helpers.t("pagination.next", default: "Next")
      end

      def item_class(path)
        path.present? ? "page-item" : "page-item disabled"
      end
  end
end
