# frozen_string_literal: true

class AddPublicProjectsIdIndex < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    # Supports public, non-forked project listings ordered by id (explore and tags).
    add_index :projects, :id,
              name: "index_projects_on_id_public_not_forked",
              where: "project_access_type = 'Public' AND forked_project_id IS NULL",
              order: { id: :desc },
              algorithm: :concurrently
  end
end
