class AddUniqueIndexToProjectsSlugAuthor < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :projects, [:slug, :author_id], unique: true, name: "index_projects_on_slug_and_author_id", algorithm: :concurrently
  end
end

class AddHomePageIndexToProjects < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :projects, [:project_access_type, :forked_project_id, :image_preview],
              name: "home_page",
              where: "project_access_type = 'Public' AND forked_project_id IS NULL AND image_preview <> 'default.png'",
              algorithm: :concurrently
  end
end
