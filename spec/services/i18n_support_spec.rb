# frozen_string_literal: true

require "rails_helper"

RSpec.describe I18nSupport do
  describe ".locale_options_for_select" do
    it "places the default locale first" do
      options = described_class.locale_options_for_select
      expect(options.first).to eq(["English", I18n.default_locale.to_s])
      expect(options).to match_array(described_class.locale_names)
    end
  end

  describe ".resolve_locale" do
    it "returns default locale when value is nil or blank" do
      expect(described_class.resolve_locale(nil)).to eq(I18n.default_locale)
      expect(described_class.resolve_locale("")).to eq(I18n.default_locale)
    end

    it "resolves valid string and symbol locale codes" do
      expect(described_class.resolve_locale("fr")).to eq(:fr)
      expect(described_class.resolve_locale(" ar ")).to eq(:ar)
      expect(described_class.resolve_locale(:ja)).to eq(:ja)
    end

    it "resolves array values returned by Lookbook display options" do
      expect(described_class.resolve_locale(%w[French fr])).to eq(:fr)
      expect(described_class.resolve_locale('["Arabic", "ar"]')).to eq(:ar)
    end

    it "falls back to default locale for unsupported or malformed values" do
      expect(described_class.resolve_locale("xx")).to eq(I18n.default_locale)
      expect(described_class.resolve_locale("[invalid json")).to eq(I18n.default_locale)
    end
  end
end
