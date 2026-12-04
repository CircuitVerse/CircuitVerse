class DeduplicateProjectSlugs < ActiveRecord::Migration[8.1]
  def up
    # Find and fix duplicate slugs per author
    duplicates = ActiveRecord::Base.connection.execute(<<-SQL)
      SELECT slug, author_id, array_agg(id ORDER BY created_at) as ids
      FROM projects
      GROUP BY slug, author_id
      HAVING count(*) > 1
    SQL

    duplicates.each do |row|
      ids = row['ids'].gsub('{','').gsub('}','').split(',').map(&:to_i)
      # Keep the first (oldest), rename the rest
      ids[1..-1].each_with_index do |id, index|
        new_slug = "#{row['slug']}-#{id}"
        ActiveRecord::Base.connection.execute("UPDATE projects SET slug = '#{new_slug}' WHERE id = #{id}")
      end
    end
  end

  def down
    # Cannot easily reverse - would need to track original slugs
    raise ActiveRecord::IrreversibleMigration
  end
end
