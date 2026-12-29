# frozen_string_literal: true

class AddScalingIndexesToCircuitverse < ActiveRecord::Migration[8.1]
  disable_ddl_transaction!

  def change
    add_index :projects, %i[created_at id],
              order: { created_at: :desc, id: :desc },
              where: "project_access_type = 'Public'",
              name: "idx_projects_public_created",
              algorithm: :concurrently,
              if_not_exists: true

    add_index :projects, :id,
              order: { id: :asc },
              where: "project_access_type = 'Public'",
              name: "idx_projects_public_id",
              algorithm: :concurrently,
              if_not_exists: true

    add_index :projects, :id,
              order: { id: :desc },
              where: "project_access_type = 'Public' AND forked_project_id IS NULL",
              name: "idx_projects_public_not_forked_id",
              algorithm: :concurrently,
              if_not_exists: true

    add_index :projects, %i[author_id created_at id],
              order: { created_at: :desc, id: :desc },
              name: "idx_projects_author_created",
              algorithm: :concurrently,
              if_not_exists: true
  end
end
