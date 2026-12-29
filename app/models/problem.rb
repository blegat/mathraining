#encoding: utf-8

# == Schema Information
#
# Table name: problems
#
#  id               :integer          not null, primary key
#  archiving_date   :date
#  correctors_only  :boolean          default(FALSE)
#  explanation      :text             default("-")
#  first_solve_time :datetime
#  last_solve_time  :datetime
#  level            :integer
#  markscheme       :text             default("-")
#  nb_solves        :integer          default(0)
#  number           :integer          default(1)
#  origin           :string
#  position         :integer          default(0)
#  publication_date :date
#  reviewed         :boolean          default(FALSE)
#  statement        :text
#  status           :integer          default("waiting_publication")
#  section_id       :integer
#  virtualtest_id   :integer          default(0)
#
# Indexes
#
#  index_problems_on_number            (number) UNIQUE
#  index_problems_on_publication_date  (publication_date)
#  index_problems_on_section_id        (section_id)
#
include ApplicationHelper

class Problem < ActiveRecord::Base

  enum :status, {:waiting_publication => 0, # not shown yet to students
                 :published           => 1, # can be solved by students
                 :archived            => 2} # submissions are not allowed anymore

  # BELONGS_TO, HAS_MANY

  has_and_belongs_to_many :chapters, -> {distinct}
  belongs_to :section
  belongs_to :virtualtest, optional: true

  has_many :submissions, dependent: :destroy
  has_many :solvedproblems, dependent: :destroy
  has_many :users, through: :solvedproblems
  has_many :externalsolutions, dependent: :destroy
  has_many :savedreplies, dependent: :destroy
  has_one :subject

  # VALIDATIONS

  validates :number, presence: true, uniqueness: true, numericality: { greater_than: 0 }
  validates :statement, presence: true, length: { maximum: 16000 } # Limited to 8000 in the form but end-of-lines count twice
  validates :explanation, presence: true, length: { maximum: 16000 } # Limited to 8000 in the form but end-of-lines count twice
  validates :markscheme, presence: true, length: { maximum: 16000 } # Limited to 8000 in the form but end-of-lines count twice
  validates :origin, length: { maximum: 255 }
  validates :level, presence: true, numericality: { greater_than: 0, less_than_or_equal_to: 5 }
  validates :nb_solves, presence: true, numericality: { greater_or_equal_to: 0 }
  
  # OTHER METHODS

  # Return the value of the problem
  def value
    return 15*level
  end
  
  # Return the number with the star if archived
  def full_number
    return self.number.to_s + (self.archived? ? "*" : "")
  end
  
  # Compute a new number for this problem
  def compute_new_number
    x = 0
    loop do
      x = self.section.id * 1000 + self.level * 100 + rand(100)
      break if Problem.where(:number => x).count == 0
    end
    return x
  end
  
  # Tell if the problem can be seen by the given user
  def can_be_seen_by(user, no_new_submission, check_if_published = true)
    return true if user.admin?
    return false if check_if_published && self.waiting_publication?
    return false if check_if_published && self.correctors_only? && !user.corrector?
    return false if user.rating < 200
    return false if no_new_submission && self.submissions.where(:user => user).where.not(:status => :draft).count == 0
    if self.virtualtest_id == 0 # Not in a virtualtest: prerequisites should be completed
      self.chapters.each do |c|
        return false if !user.chap_solved?(c)
      end
    else # In a virtualtest: the user should have finished the test
      return false if user.test_status(self.virtualtest) != "finished"
    end
    return true
  end
  
  # Update nb_solves, first_solve_time and last_solve_time
  def update_stats
    real_nb_solves = self.solvedproblems.count
    if real_nb_solves >= 1
      real_first_solve_time = self.solvedproblems.order(:resolution_time).first.resolution_time
      real_last_solve_time = self.solvedproblems.order(:resolution_time).last.resolution_time
    else
      real_first_solve_time = nil
      real_last_solve_time = nil
    end
    if self.nb_solves != real_nb_solves || self.first_solve_time != real_first_solve_time || self.last_solve_time != real_last_solve_time
      self.update(:nb_solves => real_nb_solves, :first_solve_time => real_first_solve_time, :last_solve_time => real_last_solve_time)
    end
  end
  
  # Prepublish the problem (only for correctors)
  def set_prepublished
    if self.waiting_publication?
      self.update(:status => :published, :correctors_only => true)
      section = self.section
      section.update_attribute(:max_score, section.max_score + self.value)
    end
  end
  
  # Publish the problem (for everybody)
  def set_published
    set_prepublished if self.waiting_publication?
    self.update_attribute(:correctors_only, false)
  end
  
  # Archive a problem
  def set_archived
    if self.published?
      self.archived!
      section = self.section
      section.update_attribute(:max_score, section.max_score - self.value)
      # Deduct the problem points for all users who solved it
      ActiveRecord::Base.connection.execute("UPDATE users SET rating = rating - #{self.value} FROM solvedproblems WHERE users.id = solvedproblems.user_id AND solvedproblems.problem_id = #{self.id}")
      ActiveRecord::Base.connection.execute("UPDATE pointspersections SET points = points - #{self.value} FROM solvedproblems WHERE pointspersections.user_id = solvedproblems.user_id AND solvedproblems.problem_id = #{self.id} AND pointspersections.section_id = #{self.section_id}")
      # Remove the draft submissions
      self.submissions.where(:status => :draft).destroy_all
    end
  end
  
  # Update the nb_solves, first_solve_time and last_solve_time of all problems (done every wednesday at 3 am (see schedule.rb))
  # NB: They are more or less maintained correct, but not when a user is deleted for instance
  def self.update_all_stats
    Problem.where.not(:status => :waiting_publication).each do |p|
      p.update_stats
    end
  end
  
  # Automatically archive the problems whose archiving date is today (done every day at midnight (see schedule.rb))
  def self.auto_archive
    today = get_today_around_midnight
    return if today.nil?
    Problem.where(:status => :published, :archiving_date => today).each do |p|
      p.set_archived
    end
  end
  
  # Automatically prepublish the problems whose publication date is today (done every day at 8 am (see schedule.rb))
  def self.auto_prepublish
    Problem.where(:status => :waiting_publication, :publication_date => Date.today).each do |p|
      p.set_prepublished
    end
  end
  
  # Automatically publish the problems whose publication date is today (done every day at 8 pm (see schedule.rb))
  def self.auto_publish
    Problem.where(:status => [:waiting_publication, :published], :publication_date => Date.today).each do |p|
      p.set_published
    end
  end
end
