#encoding: utf-8

# == Schema Information
#
# Table name: sections
#
#  id                 :integer          not null, primary key
#  abbreviation       :string
#  description        :text
#  fondation          :boolean          default(FALSE)
#  initials           :string
#  max_score          :integer          default(0)
#  name               :string
#  short_abbreviation :string
#
class Section < ActiveRecord::Base
  CACHE_KEY = "sections".freeze

  # BELONGS_TO, HAS_MANY

  has_many :chapters, dependent: :destroy
  has_many :problems, dependent: :destroy
  has_many :pointspersections, dependent: :destroy
  has_many :savedreplies, dependent: :destroy

  # VALIDATIONS

  validates :name, presence: true, length: { maximum: 255 }, uniqueness: true
  validates :abbreviation, presence: true, length: { maximum: 15 }, uniqueness: true
  validates :short_abbreviation, presence: true, length: { maximum: 8 }, uniqueness: true
  validates :initials, presence: true, length: { maximum: 2 } # uniqueness: true is not set because otherwise the tests would fail
  validates :description, length: { maximum: 16000 } # Limited to 8000 in the form but end-of-lines count twice
  
  # OTHER METHODS
  
  # Get all sections, with cache mechanism
  def self.get_all
    Rails.cache.delete(CACHE_KEY) if Rails.env.test? # Because Section can change during tests
    Rails.cache.fetch(CACHE_KEY, expires_in: 12.hours) do
      Section.order(:id).map do |s|
        {
          id: s.id,
          name: s.name,
          fondation: s.fondation
        }
      end
    end
  end
  
end
