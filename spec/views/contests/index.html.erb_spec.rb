# -*- coding: utf-8 -*-
require "spec_helper"

describe "contests/index.html.erb", type: :view, contest: true do

  subject { rendered }

  let(:admin) { FactoryBot.create(:admin) }
  let(:user_bad) { FactoryBot.create(:user) }
  let(:user) { FactoryBot.create(:advanced_user) }
  let(:user2) { FactoryBot.create(:advanced_user) }
  let(:user_organizer) { FactoryBot.create(:user) }
  let!(:contest) { FactoryBot.create(:contest, num_problems: 2) }
  let!(:contestproblem1) { FactoryBot.create(:contestproblem, contest: contest) }
  let!(:contestproblem2) { FactoryBot.create(:contestproblem, contest: contest) }
  
  before do
    contest.organizers << user_organizer
    assign(:contest, contest)
  end
  
  context "if the contest is in construction" do
    before do
      contest.in_construction!
      contestproblem1.in_construction!
      contestproblem2.in_construction!
      contest.update_details # To have correct statistics
    end
    
    context "if the user is an admin" do
      before { sign_in_view(admin) }
        
      it "renders the contest correctly" do
        render template: "contests/index"
        should have_selector("table", class: "greyy")
        should have_link("Concours ##{contest.number}", href: contest_path(contest))
        should have_content("(à venir)")
        should have_content("Aucun problème corrigé")
        should have_link("Ajouter un concours")
      end
    end
    
    context "if the user is an organizer" do
      before { sign_in_view(user_organizer) }
        
      it "renders the contest correctly" do
        render template: "contests/index"
        should have_selector("table", class: "greyy")
        should have_link("Concours ##{contest.number}", href: contest_path(contest))
        should have_content("(à venir)")
        should have_content("Aucun problème corrigé")
        should have_no_link("Ajouter un concours")
      end
    end
    
    context "if the user is not an organizer" do
      before { sign_in_view(user_bad) }
        
      it "does not render the contest" do
        render template: "contests/index"
        should have_no_selector("table", class: "greyy")
        should have_no_link("Concours ##{contest.number}", href: contest_path(contest))
      end
    end
  end
  
  context "if the contest is not started yet" do
    before do
      contest.in_progress!
      contestproblem1.not_started_yet!
      contestproblem2.not_started_yet!
      contest.update_details # To have correct statistics
      contest.compute_new_contest_rankings # To have correct statistics
    end
    
    context "if the user can participate" do
      before { sign_in_view(user) }
        
      it "renders the page correctly" do
        render template: "contests/index"
        should have_selector("table", class: "greyy")
        should have_link("Concours ##{contest.number}", href: contest_path(contest))
        should have_content("(à venir)")
        should have_content("Aucun problème corrigé")
      end
    end
    
    context "if the user cannot participate" do
      before { sign_in_view(user_bad) }
        
      it "renders the page correctly" do
        render template: "contests/index"
        should have_content("Les problèmes des concours sont accessibles par tous, mais il est nécessaire d'avoir au moins 200 points pour y participer.")
        should have_selector("table", class: "greyy")
        should have_link("Concours ##{contest.number}", href: contest_path(contest))
      end
    end
  end
  
  context "if the contest is in progress" do
    before do
      contest.in_progress!
      contestproblem1.corrected!
      contestproblem2.in_progress!
      contest.update_details # To have correct statistics
      contest.compute_new_contest_rankings # To have correct statistics
    end
    
    context "if the user can participate" do
      before { sign_in_view(user) }
        
      it "renders the page correctly" do
        render template: "contests/index"
        should have_selector("table", class: "orangey")
        should have_link("Concours ##{contest.number}", href: contest_path(contest))
        should have_content("(en cours)")
        should have_content("Après 1 problème :")
        should have_content("Personne n'a résolu de problème")
      end
    end
  end
  
  context "if the contest is finished" do
    let!(:contestsolution) { FactoryBot.create(:contestsolution, contestproblem: contestproblem1, user: user, score: 5, corrected: true) }
    let!(:contestsolution2) { FactoryBot.create(:contestsolution, contestproblem: contestproblem1, user: user2, score: 3, corrected: true) }
    before do
      contest.completed!
      contestproblem1.corrected!
      contestproblem2.corrected!
      contest.update_details # To have correct statistics
      contest.compute_new_contest_rankings # To have correct statistics
    end
    
    context "if the user can participate" do
      before { sign_in_view(user) }
        
      it "renders the page correctly" do
        render template: "contests/index"
        should have_selector("table", class: "yellowy")
        should have_link("Concours ##{contest.number}", href: contest_path(contest))
        should have_content("(terminé)")
        should have_content("À la fin du concours :")
        should have_content("2 participants classés")
        should have_content("Meilleur score : 5/14 (1 fois)")
      end
    end
  end
end
