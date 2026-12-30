# frozen_string_literal: true

class Tag < ApplicationRecord
  has_many :taggings, dependent: :destroy
  has_many :projects, through: :taggings

  normalizes :name, with: ->(name) { name.to_s.strip }

  validates :name, presence: true
  validates :name, length: { minimum: 1 }
  validates :name, uniqueness: { case_sensitive: false }

  scope :with_name_insensitive, ->(name) { where("LOWER(name) = ?", name.to_s.strip.downcase) }

  def self.named(name)
    with_name_insensitive(name).first
  end

  def self.find_or_create_with_name!(name)
    normalized = name.to_s.strip
    named(normalized) || create!(name: normalized)
  rescue ActiveRecord::RecordNotUnique, ActiveRecord::RecordInvalid
    named(normalized) || raise
  end

  def self.find_or_create_all_with_names!(names)
    normalized_names = names.map { |n| n.to_s.strip }
                            .compact_blank
                            .uniq(&:downcase)
    return [] if normalized_names.empty?

    existing_by_downcase = where("LOWER(name) IN (?)", normalized_names.map(&:downcase))
                           .index_by { |tag| tag.name.downcase }

    missing_names = normalized_names.reject { |name| existing_by_downcase.key?(name.downcase) }

    if missing_names.any?
      now = Time.current
      insert_all(missing_names.map { |name| { name: name, created_at: now, updated_at: now } }) # rubocop:disable Rails/SkipsModelValidations
      created_by_downcase = where("LOWER(name) IN (?)", missing_names.map(&:downcase))
                            .index_by { |tag| tag.name.downcase }
      existing_by_downcase.merge!(created_by_downcase)
    end

    normalized_names.map do |name|
      existing_by_downcase[name.downcase] || find_or_create_with_name!(name)
    end
  end
end
