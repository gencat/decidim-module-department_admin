# frozen_string_literal: true

require "spec_helper"

describe "Admin manages participatory processes", :versioning do
  let(:organization) { create(:organization) }
  let(:area) { create(:area, organization:) }
  let!(:department) { create(:department, organization:) }
  let(:department_admin) { create(:department_admin, :confirmed, organization:, area:, department:) }

  let!(:participatory_process_groups) do
    create_list(:participatory_process_group, 3, organization:)
  end

  before do
    switch_to_host(organization.host)
    login_as department_admin, scope: :user
    visit decidim_admin_participatory_processes.participatory_processes_path
  end

  # it_behaves_like "manage processes examples"
  # it_behaves_like "manage processes announcements"

  context "with processes" do
    let!(:participatory_process) { create(:participatory_process, organization:, department:, participatory_process_group: participatory_process_groups.first) }

    it "browses the list of processes" do
      visit decidim_admin_participatory_processes.participatory_processes_path
      expect(page).to have_content(translated(participatory_process.title))
    end
  end

  context "when creating a participatory process" do
    let(:image1_filename) { "city.jpeg" }
    let(:image1_path) { Decidim::Dev.asset(image1_filename) }

    let(:image2_filename) { "city2.jpeg" }
    let(:image2_path) { Decidim::Dev.asset(image2_filename) }

    before do
      click_on "New process"
    end

    it "shows department field as disabled with department admin department pre-selected" do
      within ".new_participatory_process" do
        department_select = find("#participatory_process_decidim_department_admin_department_id")

        expect(department_select).to be_present
        expect(department_select[:disabled]).to eq("true")
        expect(department_select.value).to eq(department.id.to_s)
      end
    end

    context "when user is a regular admin" do
      let(:department_admin) { create(:user, :admin, :confirmed, organization:) }

      it "shows department field as enabled" do
        within ".new_participatory_process" do
          department_select = find("#participatory_process_decidim_department_admin_department_id")

          expect(department_select).to be_present
          expect(department_select[:disabled]).not_to eq("true")
        end
      end
    end

    it "creates a new participatory process with department admin's department" do
      within ".new_participatory_process" do
        fill_in_i18n(
          :participatory_process_title,
          "#participatory_process-title-tabs",
          en: "My participatory process",
          es: "Mi proceso participativo",
          ca: "El meu procés participatiu"
        )
        fill_in_i18n(
          :participatory_process_subtitle,
          "#participatory_process-subtitle-tabs",
          en: "Subtitle",
          es: "Subtítulo",
          ca: "Subtítol"
        )
        fill_in_i18n_editor(
          :participatory_process_short_description,
          "#participatory_process-short_description-tabs",
          en: "Short description",
          es: "Descripción corta",
          ca: "Descripció curta"
        )
        fill_in_i18n_editor(
          :participatory_process_description,
          "#participatory_process-description-tabs",
          en: "A longer description",
          es: "Descripción más larga",
          ca: "Descripció més llarga"
        )

        group_name = participatory_process_groups.first.title["en"]
        select group_name, from: :participatory_process_participatory_process_group_id

        fill_in :participatory_process_slug, with: "slug"
      end

      dynamically_attach_file(:participatory_process_hero_image, image1_path)

      within ".new_participatory_process" do
        find("*[type=submit]").click
      end

      expect(page).to have_admin_callout("successfully")
      expect(Decidim::ParticipatoryProcess.last.department).to eq(department)

      within ".card#steps" do
        expect(page).to have_current_path decidim_admin_participatory_processes.participatory_process_steps_path(Decidim::ParticipatoryProcess.last)
        expect(page).to have_content("Phases")
        expect(page).to have_content("Introduction")
      end
    end
  end

  context "when filtering processes" do
    let!(:private_published_process) do
      create(:participatory_process, :private, :published, organization:, department:, participatory_process_group: participatory_process_groups.first)
    end
    let!(:public_unpublished_process) do
      create(:participatory_process, :unpublished, organization:, department:, participatory_process_group: participatory_process_groups.last)
    end

    def visit_filtered(query)
      visit decidim_admin_participatory_processes.participatory_processes_path(q: query)
    end

    it "filters by private" do
      visit_filtered(private_space_eq: true)

      expect(page).to have_content(translated(private_published_process.title))
      expect(page).to have_no_content(translated(public_unpublished_process.title))
    end

    it "filters by public" do
      visit_filtered(private_space_eq: false)

      expect(page).to have_content(translated(public_unpublished_process.title))
      expect(page).to have_no_content(translated(private_published_process.title))
    end

    it "filters by published" do
      visit_filtered(published_at_null: false)

      expect(page).to have_content(translated(private_published_process.title))
      expect(page).to have_no_content(translated(public_unpublished_process.title))
    end

    it "filters by unpublished" do
      visit_filtered(published_at_null: true)

      expect(page).to have_content(translated(public_unpublished_process.title))
      expect(page).to have_no_content(translated(private_published_process.title))
    end

    it "filters by process group" do
      visit_filtered(decidim_participatory_process_group_id_eq: participatory_process_groups.last.id)

      expect(page).to have_content(translated(public_unpublished_process.title))
      expect(page).to have_no_content(translated(private_published_process.title))
    end
  end

  context "when accessing the process admins" do
    let!(:participatory_process) { create(:participatory_process, organization:, department:) }
    let!(:process_admin) { create(:process_admin, participatory_process:) }

    it "lists the process user roles" do
      visit decidim_admin_participatory_processes.participatory_process_user_roles_path(participatory_process)

      expect(page).to have_no_content("You are not authorized to perform this action")
      within "#process_admins" do
        expect(page).to have_content(process_admin.email)
      end
    end
  end

  context "when viewing the process admin menu" do
    let!(:participatory_process) { create(:participatory_process, organization:, department:, private_space:) }

    before do
      visit decidim_admin_participatory_processes.edit_participatory_process_path(participatory_process)
    end

    context "when the process is private" do
      let(:private_space) { true }

      it "shows the members menu item" do
        within_admin_sidebar_menu do
          expect(page).to have_link("Members")
        end
      end
    end

    context "when the process is not private" do
      let(:private_space) { false }

      it "does not show the members menu item" do
        within_admin_sidebar_menu do
          expect(page).to have_link("About this process")
          expect(page).to have_no_link("Members")
        end
      end
    end
  end

  context "when updating a participatory process" do
    let!(:participatory_process_3) { create(:participatory_process, organization:, department:) }

    before do
      visit decidim_admin_participatory_processes.participatory_processes_path
    end

    it "update a participatory process without images does not delete them" do
      click_on translated(participatory_process_3.title)
      within_admin_sidebar_menu do
        click_on "About this process"
      end

      click_on "Update"

      expect(participatory_process_3.reload.department).to eq(department)
      expect(page).to have_admin_callout("successfully")

      hero_blob = participatory_process_3.hero_image.blob
      within %([data-active-uploads] [data-filename="#{hero_blob.filename}"]) do
        src = page.find("img")["src"]
        expect(src).to be_blob_url(hero_blob)
      end
    end

    context "when user is a regular admin" do
      let(:department_admin) { create(:user, :admin, :confirmed, organization:) }
      let!(:other_department) { create(:department, organization:, name: { en: "Other department" }) }

      before do
        visit decidim_admin_participatory_processes.edit_participatory_process_path(participatory_process_3)
      end

      it "removes the assigned department" do
        select "Select a department", from: :participatory_process_decidim_department_admin_department_id
        click_on "Update"

        expect(page).to have_admin_callout("successfully")
        expect(participatory_process_3.reload.department).to be_nil
        expect(page).to have_select("participatory_process_decidim_department_admin_department_id", selected: "Select a department")
      end

      it "updates the assigned department" do
        select "Other department", from: :participatory_process_decidim_department_admin_department_id
        click_on "Update"

        expect(page).to have_admin_callout("successfully")
        expect(participatory_process_3.reload.department).to eq(other_department)
      end

      it "keeps the empty selection if the form is invalid" do
        other_process = create(:participatory_process, organization:)
        select "Select a department", from: :participatory_process_decidim_department_admin_department_id
        fill_in :participatory_process_slug, with: other_process.slug
        click_on "Update"

        expect(page).to have_admin_callout("problem")
        expect(page).to have_select("participatory_process_decidim_department_admin_department_id", selected: "Select a department")
        expect(participatory_process_3.reload.department).to eq(department)
      end
    end
  end
end
