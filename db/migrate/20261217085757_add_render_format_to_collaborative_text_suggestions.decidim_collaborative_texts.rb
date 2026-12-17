# frozen_string_literal: true

# This migration comes from decidim_collaborative_texts (originally 20261201120000)
class AddRenderFormatToCollaborativeTextSuggestions < ActiveRecord::Migration[7.2]
  def change
    add_column :decidim_collaborative_texts_suggestions, :render_format, :integer
  end
end
