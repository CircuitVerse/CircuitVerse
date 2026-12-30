# frozen_string_literal: true

class EnforceGlobalUniqueProjectSlugs < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def up
    safety_assured { deduplicate_global_slugs }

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

    def deduplicate_global_slugs
      duplicate_groups = select_rows(<<~SQL.squish)
        SELECT slug, ARRAY_AGG(id ORDER BY created_at ASC, id ASC)
        FROM projects
        WHERE slug IS NOT NULL
        GROUP BY slug
        HAVING COUNT(*) > 1
      SQL

      duplicate_groups.each do |slug, raw_ids|
        ids = parse_pg_array(raw_ids)
        ids.drop(1).each do |id|
          new_slug = next_available_slug(slug, id)
          quoted_slug = connection.quote(new_slug)
          execute("UPDATE projects SET slug = #{quoted_slug} WHERE id = #{id}")
        end
      end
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
      quoted_candidate = connection.quote(candidate)
      select_value("SELECT 1 FROM projects WHERE slug = #{quoted_candidate} LIMIT 1").present?
    end
end
