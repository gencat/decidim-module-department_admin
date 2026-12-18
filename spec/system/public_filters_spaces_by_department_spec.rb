# frozen_string_literal: true

require "spec_helper"

describe "Public participatory spaces filtered by department" do
  let(:organization) { create(:organization) }
  let!(:health) { create(:department, organization:, name: { en: "Health" }) }
  let!(:education) { create(:department, organization:, name: { en: "Education" }) }
  let!(:other_department) { create(:department, name: { en: "Other organization" }) }
  let!(:taxonomy) { create(:taxonomy, :with_parent, organization:, name: { en: "Topic" }) }
  let(:taxonomy_filter) { create(:taxonomy_filter, root_taxonomy: taxonomy.parent, participatory_space_manifests: [manifest]) }
  let!(:taxonomy_filter_item) { create(:taxonomy_filter_item, taxonomy_filter:, taxonomy_item: taxonomy) }

  before { switch_to_host(organization.host) }

  shared_examples "a public department filter" do
    let!(:health_space) { create(factory, :published, organization:, department: health, title: { en: "Health space" }, taxonomies: [taxonomy]) }
    let!(:education_space) { create(factory, :published, organization:, department: education, title: { en: "Education space" }) }
    let!(:unassigned_space) { create(factory, :published, organization:, title: { en: "Unassigned space" }) }

    it "lists organization departments by name in the last filter and filters the results" do
      visit list_path

      within("#dropdown-menu-filters") do
        expect(all(".filter-container > button").last).to have_content("Department")
        within("#panel-dropdown-menu-department") do
          expect(all("label").map(&:text)).to eq(%w(All Education Health))
          click_filter_item "Health"
        end
      end

      within(grid) do
        expect(page).to have_content("Health space")
        expect(page).to have_no_content("Education space")
        expect(page).to have_no_content("Unassigned space")
      end

      within("#panel-dropdown-menu-department") { click_filter_item "All" }

      within(grid) do
        expect(page).to have_content("Health space")
        expect(page).to have_content("Education space")
        expect(page).to have_content("Unassigned space")
      end
    end

    it "combines the department and taxonomy filters" do
      filters = {
        decidim_department_admin_department_id_eq: education.id,
        with_any_taxonomies: { taxonomy.parent_id => [taxonomy.id] },
      }
      query = { filter: filters }.to_query
      visit "#{list_path}?#{query}"

      within(grid) do
        expect(page).to have_no_content("Health space")
        expect(page).to have_no_content("Education space")
        expect(page).to have_no_content("Unassigned space")
      end
    end

    it "does not expose unpublished spaces when filtering" do
      create(factory, organization:, department: health, published_at: nil, title: { en: "Unpublished space" })
      filters = { decidim_department_admin_department_id_eq: health.id }
      query = { filter: filters }.to_query
      visit "#{list_path}?#{query}"

      within(grid) do
        expect(page).to have_content("Health space")
        expect(page).to have_no_content("Unpublished space")
      end
    end
  end

  context "with processes" do
    let(:factory) { :participatory_process }
    let(:manifest) { "participatory_processes" }
    let(:grid) { "#processes-grid" }
    let(:list_path) { decidim_participatory_processes.participatory_processes_path }

    it_behaves_like "a public department filter"

    it "combines the department and date filters" do
      create(:participatory_process, :past, organization:, department: health, title: { en: "Past health process" })
      create(:participatory_process, :active, organization:, department: health, title: { en: "Active health process" })
      filters = { decidim_department_admin_department_id_eq: health.id, with_date: "past" }
      query = { filter: filters }.to_query
      visit "#{list_path}?#{query}"

      within(grid) do
        expect(page).to have_content("Past health process")
        expect(page).to have_no_content("Active health process")
      end
    end
  end

  context "with assemblies" do
    let(:factory) { :assembly }
    let(:manifest) { "assemblies" }
    let(:grid) { "#assemblies-grid" }
    let(:list_path) { decidim_assemblies.assemblies_path }

    it_behaves_like "a public department filter"
  end
end
