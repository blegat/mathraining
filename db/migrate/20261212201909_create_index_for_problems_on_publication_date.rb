class CreateIndexForProblemsOnPublicationDate < ActiveRecord::Migration[8.1]
  def change
    add_index :problems, :publication_date
  end
end
