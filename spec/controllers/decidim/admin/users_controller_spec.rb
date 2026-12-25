# frozen_string_literal: true

require "spec_helper"

module Decidim::Admin
  describe UsersController do
    # routes { Decidim::Core::Engine.routes }
    routes { Decidim::Admin::Engine.routes }

    let!(:admin_user) { create(:user, :admin, :confirmed) }
    let!(:current_user) { admin_user }
    let(:organization) { admin_user.organization }

    before do
      request.env["decidim.current_organization"] = organization
      sign_in current_user, scope: :user
    end

    describe "role filter" do
      let!(:participant) { create(:user, :confirmed, organization:) }
      let!(:department_admin_user) { create(:department_admin, :confirmed, organization:) }
      let!(:user_manager) { create(:user, :confirmed, organization:, roles: ["user_manager"]) }
      let!(:process_admin) { create(:user, :confirmed, organization:) }
      let!(:participatory_process) { create(:participatory_process, organization:, title: { en: "A Process space" }) }
      let!(:process_admin_rel) { Decidim::ParticipatoryProcessUserRole.create(role: "admin", user: process_admin, participatory_process:) }
      let!(:assembly_admin) { create(:user, :confirmed, organization:) }
      let!(:assembly) { create(:assembly, organization:, title: { en: "An Assembly space" }) }
      let!(:assembly_admin_rel) { Decidim::AssemblyUserRole.create(role: "admin", user: assembly_admin, assembly:) }

      subject { controller.filtered_collection }

      context "when not filtering" do
        it "lists all kind of admin users" do
          get :index, params: {}

          expect(subject).to include(admin_user, department_admin_user, user_manager, assembly_admin, process_admin)
          expect(subject).not_to include(participant)
          expect(response).to render_template(:index)
        end
      end

      context "when filtering by process admin email in user term" do
        it "lists the process admin user" do
          get :index, params: { q: { name_or_nickname_or_email_cont: process_admin.email.split("@").first } }

          expect(subject).to include(process_admin)
          expect(subject).not_to include(admin_user, department_admin_user, user_manager, assembly_admin, participant)
          expect(response).to render_template(:index)
        end
      end

      context "when filtering by space name" do
        it "lists the space_admins in spaces matching the given term" do
          get :index, params: { q: { name_or_nickname_or_email_cont: "space" }, filter_search: "by_process_name" }

          expect(subject).to include(process_admin, assembly_admin)
          expect(subject).not_to include(admin_user, department_admin_user, user_manager, participant)
          expect(response).to render_template(:index)
        end
      end

      context "when filtering by admin role" do
        let(:params) do
          { role: "admin" }
        end

        it "lists only users with role admin" do
          get(:index, params:)

          expect(subject).to include(admin_user)
          expect(subject).not_to include(department_admin_user, user_manager, process_admin, assembly_admin, participant)
          expect(response).to render_template(:index)
        end
      end

      context "when filtering by department_admin role" do
        let(:params) do
          { role: "department_admin" }
        end

        it "lists only users with role department_admin" do
          get(:index, params:)

          expect(subject).to include(department_admin_user)
          expect(subject).not_to include(admin_user, user_manager, process_admin, assembly_admin, participant)
          expect(response).to render_template(:index)
        end
      end

      context "when filtering by user_manager role" do
        let(:params) do
          { role: "user_manager" }
        end

        it "lists only users with role user_manager" do
          get(:index, params:)

          expect(subject).to include(user_manager)
          expect(subject).not_to include(admin_user, department_admin_user, process_admin, assembly_admin, participant)
          expect(response).to render_template(:index)
        end
      end

      context "when filtering by space_admin role" do
        let(:params) do
          { role: "space_admin" }
        end

        it "lists only users with role space_admin" do
          get(:index, params:)

          expect(subject).to include(process_admin, assembly_admin)
          expect(subject).not_to include(admin_user, department_admin_user, user_manager, participant)
          expect(response).to render_template(:index)
        end
      end
    end

    describe "POST create" do
      let!(:department) { create(:department, organization:) }
      let!(:other_department) { create(:department, organization:) }

      context "when current user is a department_admin" do
        let!(:current_user) { create(:department_admin, :confirmed, organization:, department:) }
        let!(:participant) { create(:user, :confirmed, organization:) }

        it "prevents self-escalation to organization admin" do
          post :create, params: {
            user: {
              name: current_user.name,
              email: current_user.email,
              role: "admin",
            },
          }

          expect(response).to have_http_status(:unprocessable_entity)
          expect(current_user.reload).not_to be_admin
          expect(current_user.roles).to include("department_admin")
          expect(current_user.departments).to eq([department])
        end

        it "prevents inviting a new user with the admin role" do
          expect do
            post :create, params: {
              user: {
                name: "Escalated Admin",
                email: "escalated@example.org",
                role: "admin",
              },
            }
          end.not_to change(Decidim::User, :count)

          expect(response).to have_http_status(:unprocessable_entity)
        end

        it "prevents promoting an existing user to organization admin" do
          post :create, params: {
            user: {
              name: participant.name,
              email: participant.email,
              role: "admin",
            },
          }

          expect(response).to have_http_status(:unprocessable_entity)
          expect(participant.reload).not_to be_admin
        end

        it "prevents assigning the user_manager role" do
          post :create, params: {
            user: {
              name: participant.name,
              email: participant.email,
              role: "user_manager",
            },
          }

          expect(response).to have_http_status(:unprocessable_entity)
          expect(participant.reload.roles).not_to include("user_manager")
        end

        it "prevents assigning a user to another department" do
          expect do
            post :create, params: {
              user: {
                name: "Other Dept Admin",
                email: "other-dept@example.org",
                role: "department_admin",
                decidim_department_admin_department_id: other_department.id,
              },
            }
          end.not_to change(Decidim::User, :count)

          expect(response).to have_http_status(:unprocessable_entity)
        end

        it "allows inviting a new department_admin into their own department" do
          expect do
            post :create, params: {
              user: {
                name: "Colleague",
                email: "colleague@example.org",
                role: "department_admin",
              },
            }
          end.to change(Decidim::User, :count).by(1)

          expect(response).to redirect_to(users_path)
          invited = Decidim::User.find_by(email: "colleague@example.org")
          expect(invited).not_to be_admin
          expect(invited.roles).to eq(["department_admin"])
          expect(invited.departments).to eq([department])
        end

        it "only exposes the department_admin role and own departments on new" do
          get :new

          expect(response).to have_http_status(:ok)
          form = assigns(:form)
          expect(form.available_roles_for_select.map(&:last)).to eq(["department_admin"])
          expect(form.available_departments_for_select.map(&:last)).to eq([department.id])
        end
      end

      context "when current user is an organization admin" do
        let(:other_organization) { create(:organization) }
        let!(:other_org_department) { create(:department, organization: other_organization) }

        it "prevents assigning a department from another organization" do
          expect do
            post :create, params: {
              user: {
                name: "Cross Org Admin",
                email: "cross-org@example.org",
                role: "department_admin",
                decidim_department_admin_department_id: other_org_department.id,
              },
            }
          end.not_to change(Decidim::User, :count)

          expect(response).to have_http_status(:unprocessable_entity)
        end

        it "allows inviting an organization admin without attaching a department" do
          post :create, params: {
            user: {
              name: "New Org Admin",
              email: "new-admin@example.org",
              role: "admin",
              decidim_department_admin_department_id: department.id,
            },
          }

          expect(response).to redirect_to(users_path)
          invited = Decidim::User.find_by(email: "new-admin@example.org")
          expect(invited).to be_admin
          expect(invited.departments).to be_empty
        end
      end
    end
  end
end
