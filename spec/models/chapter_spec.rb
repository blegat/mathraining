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
require "spec_helper"

describe Chapter, chapter: true do
  let!(:sec) { FactoryBot.build(:section) }
  let!(:chap) { FactoryBot.build(:chapter, section: sec) }

  subject { chap }

  it { should be_valid }

  # Name
  describe "when name is not present" do
    before { chap.name = nil }
    it { should_not be_valid }
  end
  
  describe "when name is too long" do
    before { chap.name = "a" * 256 }
    it { should_not be_valid }
  end
  
  describe "when name is already taken" do
    before do
      FactoryBot.create(:chapter, section: sec, name: chap.name)
    end
    it { should_not be_valid }
  end

  # Description
  describe "when description is not present" do
    before { chap.description = nil }
    it { should be_valid }
  end
  
  describe "when description is too long" do
    before { chap.description = "a" * 16001 }
    it { should_not be_valid }
  end

  # Level
  describe "when level is 1" do
    before { chap.level = 1 }
    it { should be_valid }
  end
  
  describe "when level is 3" do
    before { chap.level = 3 }
    it { should be_valid }
  end
  
  describe "when level is not present" do
    before { chap.level = nil }
    it { should_not be_valid }
  end

  describe "when level is zero" do
    before { chap.level = 0 }
    it { should_not be_valid }
  end

  describe "when level is greater than 3" do
    before { chap.level = 4 }
    it { should_not be_valid }
  end

  # Prerequisites
  describe "when there are some prerequisites" do
    let!(:chap1) { FactoryBot.create(:chapter) }
    let!(:chap2) { FactoryBot.create(:chapter) }
    let!(:chap3) { FactoryBot.create(:chapter) }
    let!(:chap4) { FactoryBot.create(:chapter) }
    before do
      chap1.prerequisites << chap3
      chap.save
      chap.prerequisites << chap1
      chap1.prerequisites << chap2
      chap4.prerequisites << chap
      # chap4 < chap < chap1 < (chap2 & chap3)
    end
    describe "recursive_prerequisites should be correct" do
      specify do
        expect(chap.number_prerequisites).to eq(3)
        expect(chap.recursive_prerequisites).to include(chap1.id)
        expect(chap.recursive_prerequisites).to include(chap2.id)
        expect(chap.recursive_prerequisites).to include(chap3.id)
        expect(chap.recursive_prerequisites).not_to include(chap4.id)
      end
    end
  end
  
  # auto_publish
  describe "auto_publish" do
    let!(:today) { Date.today }
    let!(:section) { FactoryBot.create(:section) }
    let!(:chapter_published) { FactoryBot.create(:chapter, section: section, online: true, publication_date: today) }
    let!(:chapter_to_publish) { FactoryBot.create(:chapter, section: section, online: false, publication_date: today) }
    let!(:chapter_to_publish_tomorrow) { FactoryBot.create(:chapter, section: section, online: false, publication_date: today + 1.day) }
    let!(:exercise1) { FactoryBot.create(:exercise, chapter: chapter_published, online: false, level: 1) }
    let!(:exercise2) { FactoryBot.create(:exercise, chapter: chapter_to_publish, online: false, level: 2) }
    let!(:exercise3) { FactoryBot.create(:exercise, chapter: chapter_to_publish_tomorrow, online: false, level: 3) }
    let!(:old_max_score) { section.max_score }
    
    before do
      Chapter.auto_publish
      chapter_published.reload
      chapter_to_publish.reload
      chapter_to_publish_tomorrow.reload
      exercise1.reload
      exercise2.reload
      exercise3.reload
      section.reload
    end
    
    specify do
      expect(chapter_published.online?).to eq(true)
      expect(chapter_to_publish.online?).to eq(true)
      expect(chapter_to_publish_tomorrow.online?).to eq(false)
      expect(exercise1.online?).to eq(false)
      expect(exercise2.online?).to eq(true)
      expect(exercise3.online?).to eq(false)
      expect(section.max_score).to eq(old_max_score + exercise2.value)
    end
  end
end
