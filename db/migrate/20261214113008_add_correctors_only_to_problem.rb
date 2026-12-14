class AddCorrectorsOnlyToProblem < ActiveRecord::Migration[8.1]
  def change
    add_column :problems, :correctors_only, :boolean, :default => false
  end
end
