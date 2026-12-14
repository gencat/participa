# frozen_string_literal: true

class AddUniqueSessionIdToDecidimUsers < ActiveRecord::Migration[7.2]
  def change
    add_column :decidim_users, :unique_session_id, :string
  end
end
