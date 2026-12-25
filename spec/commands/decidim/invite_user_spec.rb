# frozen_string_literal: true

require "spec_helper"

module Decidim
  describe InviteUser do
    describe "call" do
      let(:organization) { create(:organization) }
      let!(:department) { create(:department, organization:) }
      let!(:other_department) { create(:department, organization:) }
      let(:current_user) { create(:user, :admin, :confirmed, organization:) }
      let(:role) { "department_admin" }
      let(:department_id) { department.id }
      let(:email) { "user_name@example.org" }
      let(:name) { "user_name" }

      let(:form_params) do
        {
          name:,
          email:,
          role:,
          organization:,
          invited_by: current_user,
          invitation_instructions: "invite_admin",
          decidim_department_admin_department_id: department_id,
        }
      end

      let(:form) do
        InviteUserForm.from_params(
          form_params
        ).with_context(
          current_organization: organization,
          current_user:
        )
      end

      let(:command) { described_class.new(form) }

      context "when invited by an organization admin" do
        it "invites a new department_admin with the selected department" do
          expect { command.call }.to broadcast(:ok)

          user = Decidim::User.find_by(email:)
          expect(user).to be_present
          expect(user).not_to be_admin
          expect(user.roles).to eq(["department_admin"])
          expect(user.departments).to eq([department])
        end

        context "when role is admin" do
          let(:role) { "admin" }

          it "invites an admin without attaching a department" do
            expect { command.call }.to broadcast(:ok)

            user = Decidim::User.find_by(email:)
            expect(user).to be_admin
            expect(user.roles).to be_empty
            expect(user.departments).to be_empty
          end
        end

        context "when promoting an existing department_admin to admin" do
          let!(:existing_user) { create(:department_admin, :confirmed, organization:, department:) }
          let(:email) { existing_user.email }
          let(:name) { existing_user.name }
          let(:role) { "admin" }

          it "clears department_admin role and departments and promotes to admin" do
            expect { command.call }.to broadcast(:ok)

            existing_user.reload
            expect(existing_user).to be_admin
            expect(existing_user.roles).not_to include("department_admin")
            expect(existing_user.departments).to be_empty
          end
        end

        context "when reorganizing an existing department_admin to another department" do
          let!(:existing_user) { create(:department_admin, :confirmed, organization:, department:) }
          let(:email) { existing_user.email }
          let(:name) { existing_user.name }
          let(:department_id) { other_department.id }

          it "replaces the assigned department" do
            expect { command.call }.to broadcast(:ok)
            expect(existing_user.reload.departments).to eq([other_department])
          end
        end

        context "when selecting a department from another organization" do
          let(:other_organization) { create(:organization) }
          let!(:other_org_department) { create(:department, organization: other_organization) }
          let(:department_id) { other_org_department.id }

          it "broadcasts invalid and does not create the user" do
            expect { command.call }.to broadcast(:invalid)
            expect(Decidim::User.find_by(email:)).to be_nil
          end
        end
      end

      context "when invited by a department_admin" do
        let(:current_user) { create(:department_admin, :confirmed, organization:, department:) }
        let(:department_id) { nil }

        it "invites a new department_admin into the inviter's department" do
          expect { command.call }.to broadcast(:ok)

          user = Decidim::User.find_by(email:)
          expect(user).to be_present
          expect(user).not_to be_admin
          expect(user.roles).to eq(["department_admin"])
          expect(user.departments).to eq([department])
        end

        context "when explicitly specifying their own department" do
          let(:department_id) { department.id }

          it "invites a new department_admin into that department" do
            expect { command.call }.to broadcast(:ok)

            user = Decidim::User.find_by(email:)
            expect(user.departments).to eq([department])
          end
        end

        context "when re-inviting an existing user already in the same department" do
          let!(:existing_user) { create(:department_admin, :confirmed, organization:, department:) }
          let(:email) { existing_user.email }
          let(:name) { existing_user.name }

          it "does not duplicate the department association" do
            expect { command.call }.to broadcast(:ok)
            expect(existing_user.reload.departments).to eq([department])
          end
        end

        context "when attempting to assign the admin role" do
          let(:role) { "admin" }

          it "broadcasts invalid and does not create an admin" do
            expect { command.call }.to broadcast(:invalid)
            expect(Decidim::User.find_by(email:)).to be_nil
          end
        end

        context "when attempting to self-escalate to admin" do
          let(:email) { current_user.email }
          let(:name) { current_user.name }
          let(:role) { "admin" }

          it "broadcasts invalid and keeps the user as department_admin" do
            expect { command.call }.to broadcast(:invalid)

            current_user.reload
            expect(current_user).not_to be_admin
            expect(current_user.roles).to include("department_admin")
            expect(current_user.departments).to eq([department])
          end
        end

        context "when attempting to assign the user_manager role" do
          let(:role) { "user_manager" }

          it "broadcasts invalid" do
            expect { command.call }.to broadcast(:invalid)
            expect(Decidim::User.find_by(email:)).to be_nil
          end
        end

        context "when attempting to assign another department" do
          let(:department_id) { other_department.id }

          it "broadcasts invalid" do
            expect { command.call }.to broadcast(:invalid)
            expect(Decidim::User.find_by(email:)).to be_nil
          end
        end

        context "when the department_admin has no departments assigned" do
          let(:current_user) { create(:department_admin, :confirmed, organization:) }

          it "invites the user without crashing" do
            expect { command.call }.to broadcast(:ok)

            user = Decidim::User.find_by(email:)
            expect(user.roles).to eq(["department_admin"])
            expect(user.departments).to be_empty
          end
        end
      end

      context "when called for a non-admin space invitation without a role" do
        let(:current_user) { create(:department_admin, :confirmed, organization:, department:) }
        let(:plain_user_form_class) do
          Struct.new(:name, :email, :organization, :admin, :invited_by, :invitation_instructions, :role, :invalid?, keyword_init: true)
        end
        let(:form) do
          plain_user_form_class.new(
            name:,
            email:,
            organization:,
            admin: false,
            invited_by: current_user,
            invitation_instructions: "invite_private_user",
            role: nil,
            invalid?: false
          )
        end

        it "invites the user without attaching a department" do
          expect { command.call }.to broadcast(:ok)

          user = Decidim::User.find_by(email:)
          expect(user).to be_present
          expect(user.roles).to be_empty
          expect(user.departments).to be_empty
        end
      end
    end
  end
end
