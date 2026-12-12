# frozen_string_literal: true

if defined?(Lookbook)
  Rails.application.config.lookbook.preview_controller = "LookbookPreviewController"

  Rails.application.reloader.to_prepare do
    Rails.application.config.lookbook.preview_display_options = {
      lang: I18nSupport.locale_options_for_select
    }

    unless defined?(LookbookPreviewController)
      class LookbookPreviewController < Lookbook::PreviewController
        around_action :switch_locale

        private

          def switch_locale(&)
            locale = I18nSupport.resolve_locale(params.dig(:lookbook, :display, :lang))
            I18n.with_locale(locale, &)
          end
      end
    end
  end
end
