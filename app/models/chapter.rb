#encoding: utf-8

# == Schema Information
#
# Table name: chapters
#
#  id                      :integer          not null, primary key
#  author                  :string
#  description             :text
#  level                   :integer
#  name                    :string
#  nb_completions          :integer          default(0)
#  nb_tries                :integer          default(0)
#  online                  :boolean          default(FALSE)
#  position                :integer          default(0)
#  publication_date        :date
#  submission_prerequisite :boolean          default(FALSE)
#  section_id              :integer
#
# Indexes
#
#  index_chapters_on_name        (name) UNIQUE
#  index_chapters_on_section_id  (section_id)
#
class Chapter < ActiveRecord::Base

  # BELONGS_TO, HAS_MANY

  belongs_to :section

  has_many :theories, dependent: :destroy
  has_many :questions, dependent: :destroy
  
  has_and_belongs_to_many :users, -> { distinct } # To remember which user has completed which chapter
  has_and_belongs_to_many :problems, -> { distinct } # To remember which problem has which chapter as prerequisite
  has_and_belongs_to_many :creating_users, -> { distinct }, class_name: "User", join_table: :chaptercreations # For a non-admin user to create a chapter

  has_many :prerequisites_associations, class_name: "Prerequisite", dependent: :destroy
  has_many :prerequisites, through: :prerequisites_associations

  has_many :backwards_associations, class_name: "Prerequisite", dependent: :destroy, foreign_key: :prerequisite_id
  has_many :backwards, through: :backwards_associations, source: :chapter

  # VALIDATIONS

  validates :name, presence: true, length: { maximum: 255 }, uniqueness: true
  validates :description, length: { maximum: 16000 } # Limited to 8000 in the form but end-of-lines count twice
  validates :level, presence: true, numericality: { greater_than_or_equal_to: 1, less_than_or_equal_to: 3 }
  
  # OTHER METHODS

  # Total number of prerequisites (with recursion), used to color the prerequisite graph
  def number_prerequisites
    return recursive_prerequisites.size
  end

  # Get all prerequisites (with recursion)
  def recursive_prerequisites
    visited = Set.new
    recursive_prerequisites_aux(self, visited)
    visited.delete(self.id)
    visited.to_a
  end
  
  # To automatically renumber all questions after a change
  def renumber_questions
    return if !self.online
    i = 1
    self.questions.where(:online => true).order(:position).each do |q|
      q.update_attribute(:number, i)
      s = q.subject
      if !s.nil?
        s.update_attribute(:title, "Exercice #{i}")
      end
      i += 1
    end
  end
  
  # Update nb_tries and nb_completions
  def update_stats
    real_nb_tries = Solvedquestion.where(:question => self.questions).distinct.count(:user_id)
    real_nb_completions = self.users.count
    if self.nb_tries != real_nb_tries || self.nb_completions != real_nb_completions
      self.update(:nb_tries => real_nb_tries, :nb_completions => real_nb_completions)
    end
  end
  
  # Update the nb_tries and nb_completions of each chapter (done every monday at 3 am (see schedule.rb))
  # NB: They are more or less maintained correct, but not when a user is deleted for instance
  def self.update_all_stats
    Chapter.where(:online => true).each do |c|
      c.update_stats
    end
  end
  
  # Publish the chapter
  def set_published
    self.update(:online => true, :publication_date => Date.today)
    section = self.section
    self.questions.each do |q|
      section.max_score += q.value
      q.update_attribute(:online, true)
    end
    self.theories.each do |t|
      t.update_attribute(:online, true)
    end
    section.save
  end
  
  # Automatically publish the chapters whose publication date is today (done every day at 8 pm (see schedule.rb))
  def self.auto_publish
    Chapter.where(:online => false, :publication_date => Date.today).each do |c|
      c.set_published
    end
  end

  private

  # Helper method for recursive_prerequisites
  def recursive_prerequisites_aux(current, visited)
    unless visited.include?(current.id)
      visited.add(current.id)
      current.prerequisites.each do |current_prerequisite|
        recursive_prerequisites_aux(current_prerequisite, visited)
      end
    end
  end
end
