# frozen_string_literal: true

class I18nSupport
  DIR_MAP = {
    ar: :rtl
  }.freeze
  # @return [Array<Array<String>>] an array of arrays, each containing a locale name and its code
  def self.locale_names
    [
      %w[Arabic ar],
      %w[Bengali bn],
      %w[German de],
      %w[English en],
      %w[Spanish es],
      %w[French fr],
      %w[Hindi hi],
      %w[Japanese ja],
      %w[Malayalam ml],
      %w[Marathi mr],
      %w[Nepali ne]
    ]
  end

  def self.direction(locale)
    DIR_MAP[locale] || :ltr
  end

  def self.locale_options_for_select
    default_code = I18n.default_locale.to_s
    locale_names.sort_by { |_, code| code == default_code ? 0 : 1 }
  end

  def self.resolve_locale(raw_lang)
    code = extract_locale_code(raw_lang)
    locale = code&.to_sym
    I18n.available_locales.include?(locale) ? locale : I18n.default_locale
  end

  def self.extract_locale_code(raw_lang)
    case raw_lang
    when Array
      raw_lang.last.to_s.strip
    when Symbol
      raw_lang.to_s
    when String
      parse_string_locale(raw_lang)
    end
  end
  private_class_method :extract_locale_code

  def self.parse_string_locale(raw_lang)
    trimmed = raw_lang.strip
    return trimmed unless trimmed.start_with?("[")

    parsed = JSON.parse(trimmed)
    parsed.is_a?(Array) ? parsed.last.to_s.strip : trimmed
  rescue JSON::ParserError
    nil
  end
  private_class_method :parse_string_locale
end
