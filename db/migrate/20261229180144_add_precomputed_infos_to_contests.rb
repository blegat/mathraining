class AddPrecomputedInfosToContests < ActiveRecord::Migration[8.1]
  def change
    add_column :contests, :num_first_ranked, :integer, :default => 0
    add_column :contests, :score_first_ranked, :integer, :default => 0
    add_column :contests, :num_corrected_problems, :integer, :default => 0
  
    up_only do
      Contest.all.each do |c|
        c.update(:num_corrected_problems => c.contestproblems.where(:status => [:corrected, :in_recorrection]).count,
                 :num_first_ranked => c.contestscores.where(:rank => 1).count,
                 :score_first_ranked => (c.contestscores.where(:rank => 1).first.nil? ? 0 : c.contestscores.where(:rank => 1).first.score))
      end
    end
  end
end
