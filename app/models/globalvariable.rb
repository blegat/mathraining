#encoding: utf-8

# == Schema Information
#
# Table name: globalvariables
#
#  id      :bigint           not null, primary key
#  key     :string
#  message :text
#  value   :boolean
#
# Indexes
#
#  index_globalvariables_on_key  (key) UNIQUE
#
class Globalvariable < ActiveRecord::Base
  CACHE_KEY = "globalvariables".freeze

  # VALIDATIONS

  validates :key, presence: true, uniqueness: true
  validates :value, inclusion: [true, false]
  
  # OTHER METHODS
  
  # Get all global variables, with cache mechanism
  def self.get_all
    Rails.cache.delete(CACHE_KEY) if Rails.env.test? # Because Globalvariable can change during tests
    Rails.cache.fetch(CACHE_KEY, expires_in: 12.hours) do
      Globalvariable.order(:id).map do |g|
        {
          id: g.id,
          key: g.key,
          message: g.message,
          value: g.value
        }
      end
    end
  end
end
