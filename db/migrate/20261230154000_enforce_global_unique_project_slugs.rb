# frozen_string_literal: true

class EnforceGlobalUniqueProjectSlugs < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def up
    safety_assured { deduplicate_global_slugs }
    remove_invalid_slug_index

    add_index :projects, :slug, unique: true,
                                algorithm: :concurrently,
                                if_not_exists: true,
                                name: "index_projects_on_slug"
  end

  def down
    remove_index :projects, name: "index_projects_on_slug",
                            algorithm: :concurrently,
                            if_exists: true
  end

  private

    def remove_invalid_slug_index
      invalid = select_value(<<~SQL.squish)
        SELECT 1 FROM pg_index
        WHERE indexrelid = to_regclass('index_projects_on_slug') AND NOT indisvalid
      SQL
      return if invalid.nil?

      remove_index :projects, name: "index_projects_on_slug",
                              algorithm: :concurrently,
                              if_exists: true
    end

    def deduplicate_global_slugs
      duplicate_groups = select_rows(<<~SQL.squish)
        SELECT slug, ARRAY_AGG(id ORDER BY created_at ASC, id ASC)
        FROM projects
        WHERE slug IS NOT NULL
        GROUP BY slug
        HAVING COUNT(*) > 1
      SQL

      duplicate_groups.each do |slug, raw_ids|
        parse_pg_array(raw_ids).drop(1).each { |id| rename_duplicate_slug(id, slug) }
      end
    end

    def rename_duplicate_slug(id, old_slug)
      connection.exec_update(
        "UPDATE projects SET slug = $1 WHERE id = $2 AND slug = $3",
        "DeduplicateProjectSlug",
        [next_available_slug(old_slug, id), id, old_slug]
      )
    end

    def parse_pg_array(raw_ids)
      return raw_ids.map(&:to_i) if raw_ids.is_a?(Array)

      raw_ids.tr("{}", "").split(",").map(&:to_i)
    end

    def next_available_slug(slug, id)
      candidate = "#{slug}-#{id}"
      suffix = 0

      while slug_taken?(candidate)
        suffix += 1
        candidate = "#{slug}-#{id}-#{suffix}"
      end

      candidate
    end

    def slug_taken?(candidate)
      return true if connection.exec_query(
        "SELECT 1 FROM projects WHERE slug = $1 LIMIT 1",
        "CheckProjectSlug",
        [candidate]
      ).any?

      connection.exec_query(
        "SELECT 1 FROM friendly_id_slugs WHERE sluggable_type = 'Project' AND slug = $1 LIMIT 1",
        "CheckProjectSlugHistory",
        [candidate]
      ).any?
    end
end
