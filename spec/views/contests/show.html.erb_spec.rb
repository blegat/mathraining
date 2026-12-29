# -*- coding: utf-8 -*-
require "spec_helper"

describe "contests/show.html.erb", type: :view, contest: true do

  subject { rendered }

  let(:admin) { FactoryBot.create(:admin) }
  let(:user_bad) { FactoryBot.create(:user, rating: 0) }
  let(:user) { FactoryBot.create(:advanced_user) }
  let(:user_organizer) { FactoryBot.create(:user) }
  let(:contest) { FactoryBot.create(:contest, medal: true) }
  let(:contestproblem1) { FactoryBot.create(:contestproblem, contest: contest) }
  let(:contestproblem2) { FactoryBot.create(:contestproblem, contest: contest) }
  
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
        
      it "renders the page correctly" do
        render template: "contests/show"
        should have_content("Organisateur du concours :")
        should have_link(user_organizer.name, href: user_path(user_organizer))
        should have_link("supprimer")
        should have_button("Ajouter")
        should have_no_link("Définir les médailles")
        should have_no_link("Problèmes", href: contest_path(contest))
        should have_selector("h3", text: "Problèmes")
        expect(response).to render_template(:partial => "contests/_problems")
        should have_link("Modifier ce concours")
        should have_no_link("Ajouter un problème")
        should have_link("Mettre en ligne")
        should have_link("Supprimer ce concours")
      end
    end
    
    context "if the user is an organizer" do
      before { sign_in_view(user_organizer) }
        
      it "renders the page correctly" do
        render template: "contests/show"
        should have_content("Organisateur du concours :")
        should have_link(user_organizer.name, href: user_path(user_organizer))
        should have_no_link("supprimer")
        should have_no_button("Ajouter")
        should have_no_link("Définir les médailles")
        should have_no_link("Problèmes", href: contest_path(contest))
        should have_selector("h3", text: "Problèmes")
        expect(response).to render_template(:partial => "contests/_problems")
        should have_link("Modifier ce concours")
        should have_link("Ajouter un problème")
        should have_no_link("Mettre en ligne")
        should have_no_link("Supprimer ce concours")
      end
    end
  end
  
  context "if the contest is in progress" do
    before do
      contest.in_progress!
      contestproblem1.in_progress!
      contestproblem2.not_started_yet!
      contest.update_details # To have correct statistics
      contest.compute_new_contest_rankings # To have correct statistics
    end
    
    context "if the user is an admin" do
      before { sign_in_view(admin) }
        
      it "renders the page correctly" do
        render template: "contests/show"
        should have_no_link("supprimer")
        should have_no_button("Ajouter")
        should have_no_link("Définir les médailles")
        should have_no_link("Problèmes", href: contest_path(contest))
        should have_selector("h3", text: "Problèmes")
        expect(response).to render_template(:partial => "contests/_problems")
        should have_link("Modifier ce concours")
        should have_no_link("Ajouter un problème")
        should have_no_link("Mettre en ligne")
        should have_no_link("Supprimer ce concours")
      end
    end
    
    context "if the user is an organizer" do
      before { sign_in_view(user_organizer) }
        
      it "renders the page correctly" do
        render template: "contests/show"
        should have_no_link("Définir les médailles")
        should have_no_link("Problèmes", href: contest_path(contest))
        should have_selector("h3", text: "Problèmes")
        expect(response).to render_template(:partial => "contests/_problems")
        should have_link("Modifier ce concours")
        should have_no_link("Ajouter un problème")
      end
    end
    
    context "if the user can participate" do
      before { sign_in_view(user) }
        
      it "renders the page correctly" do
        render template: "contests/show"
        should have_no_link("Problèmes", href: contest_path(contest))
        should have_selector("h3", text: "Problèmes")
        expect(response).to render_template(:partial => "contests/_problems")
        should have_no_link("Modifier ce concours")
      end
      
      it "renders the page correctly with tab = 1" do
        render template: "contests/show", locals: {params: {tab: 1}}
        expect(response).to render_template(:partial => "contests/_problems") # Tab 1 not accessible
      end
      
      it "renders the page correctly with tab = 2" do
        render template: "contests/show", locals: {params: {tab: 2}}
        expect(response).to render_template(:partial => "contests/_problems") # Tab 2 not accessible
      end
    end
  end
  
  context "if the contest is more in progress" do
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
        render template: "contests/show"
        should have_link("Problèmes", href: contest_path(contest), class: "active")
        should have_link("Classement après 1 problème", href: contest_path(contest, :tab => 1))
        should have_link("Statistiques", href: contest_path(contest, :tab => 2))
        should have_no_selector("h3", text: "Problèmes")
        expect(response).to render_template(:partial => "contests/_problems")
      end
      
      it "renders the page correctly with tab = 1" do
        render template: "contests/show", locals: {params: {tab: 1}}
        should have_link("Classement après 1 problème", href: contest_path(contest, :tab => 1), class: "active")
        expect(response).to render_template(:partial => "contests/_results")
      end
      
      it "renders the page correctly with tab = 2" do
        render template: "contests/show", locals: {params: {tab: 2}}
        should have_link("Statistiques", href: contest_path(contest, :tab => 2), class: "active")
        expect(response).to render_template(:partial => "contests/_statistics")
      end
      
      it "renders the page correctly with tab = 3" do # Does not exist => tab = 0
        render template: "contests/show", locals: {params: {tab: 3}}
        should have_link("Problèmes", href: contest_path(contest), class: "active")
      end
    end
  end
  
  context "if the contest is corrected" do
    before do
      contest.completed!
      contestproblem1.corrected!
      contestproblem2.corrected!
      contest.update_details # To have correct statistics
      contest.compute_new_contest_rankings # To have correct statistics
    end
    
    context "if the user is an organizer" do
      before { sign_in_view(user_organizer) }
        
      it "renders the page correctly" do
        render template: "contests/show"
        should have_link("Définir les médailles")
        should have_link("Problèmes", href: contest_path(contest), class: "active")
        should have_link("Classement final", href: contest_path(contest, :tab => 1))
        should have_link("Statistiques", href: contest_path(contest, :tab => 2))
        should have_no_selector("h3", text: "Problèmes")
        expect(response).to render_template(:partial => "contests/_problems")
      end
      
      it "renders the page correctly with tab = 1" do
        render template: "contests/show", locals: {params: {tab: 1}}
        should have_link("Classement final", href: contest_path(contest, :tab => 1), class: "active")
        expect(response).to render_template(:partial => "contests/_results")
      end
      
      it "renders the page correctly with tab = 2" do
        render template: "contests/show", locals: {params: {tab: 2}}
        should have_link("Statistiques", href: contest_path(contest, :tab => 2), class: "active")
        expect(response).to render_template(:partial => "contests/_statistics")
      end
    end
  end
end
