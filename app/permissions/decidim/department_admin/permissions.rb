# frozen_string_literal: true

module Decidim
  module DepartmentAdmin
    class Permissions < Decidim::DefaultPermissions
      class << self
        attr_writer :delegate_chain, :configurable_checks
      end

      class << self
        attr_reader :delegate_chain, :configurable_checks
      end

      delegate :delegate_chain, to: :class

      # Applications with custom modules can configure their checks in an initializer.
      # The checks will be executed in `has_permissions?`, and the syntax should be like:
      #
      # <code>
      # Decidim::DepartmentAdmin::Permissions.configurable_checks= [
      #  {permission_for?: [:admin, :enter, :space_area, space_name: :courses]}
      # ]
      # </code>
      def configurable_checks
        ::Decidim::DepartmentAdmin::Permissions.configurable_checks || []
      end

      def permissions
        # byebug if same_action?(permission_action, :admin, :read, :global_moderation)

        current_permission_action = permission_action
        if permission_action.scope == :admin && user&.admin? && department_permission?(permission_action)
          current_permission_action.allow!
        elsif permission_action.scope == :admin && user&.department_admin?
          current_permission_action = apply_department_admin_permissions!
        elsif delegate_chain.present?
          # not admin or not a department_admin, use the standard permissions
          delegate_chain.inject(permission_action) do |injected_permission_action, permission_class|
            permission_class.new(user, injected_permission_action, context).permissions
          end
        else
          super
        end

        current_permission_action
      end

      def apply_department_admin_permissions!
        # avoid having PermissionCannotBeDisallowedError if permission was already disallowed in the chain
        new_permission_action = permission_action.dup
        if has_permission?(new_permission_action)
          new_permission_action.allow!
          new_permission_action
        elsif delegate_chain.present?
          # if department_admin has no permissions let's apply the default permissions
          delegate_chain.inject(permission_action) do |injected_permission_action, permission_class|
            permission_class.new(user, injected_permission_action, context).permissions
          end
        else
          permission_action
        end
      end

      def has_permission?(requested_action)
        default_checks = [
          -> { permission_for?(requested_action, :admin, :read, :admin_dashboard) },
          -> { permission_for?(requested_action, :public, :read, :admin_dashboard) },

          -> { permission_for_current_space?(requested_action) },

          # PARTICIPATORY PROCESSES
          -> { permission_for?(requested_action, :admin, :enter, :space_area, space_name: :processes) },
          -> { permission_for?(requested_action, :admin, :read, :process_list) },
          -> { permission_for?(requested_action, :admin, :create, :process) },
          -> { same_department_permission_for?(requested_action, :admin, :preview, :process, restricted_rsrc: context[:process]) },
          -> { same_department_permission_for?(requested_action, :admin, :update, :process, restricted_rsrc: context[:process]) },
          -> { same_department_permission_for?(requested_action, :admin, :publish, :process, restricted_rsrc: context[:process]) },
          -> { same_department_permission_for?(requested_action, :admin, :unpublish, :process, restricted_rsrc: context[:process]) },
          -> { permission_for?(requested_action, :admin, :import, :process) },

          # STEPS
          -> { permission_for?(requested_action, :admin, :read, :process_step) },
          -> { permission_for?(requested_action, :admin, :create, :process_step) },
          -> { same_department_permission_for?(requested_action, :admin, :update, :process_step, restricted_rsrc: context[:process_step]&.participatory_process) },
          -> { same_department_permission_for?(requested_action, :admin, :activate, :process_step, restricted_rsrc: context[:process_step]&.participatory_process) },
          -> { same_department_permission_for?(requested_action, :admin, :destroy, :process_step, restricted_rsrc: context[:process_step]&.participatory_process) },
          # COMPONENTS
          -> { permission_for?(requested_action, :admin, :read, :component) },
          -> { permission_for?(requested_action, :admin, :create, :component) },
          -> { same_department_permission_for?(requested_action, :admin, :update, :component, restricted_rsrc: context[:component]&.participatory_space) },
          -> { same_department_permission_for?(requested_action, :admin, :manage, :component, restricted_rsrc: context[:component]&.participatory_space) },
          -> { same_department_permission_for?(requested_action, :admin, :destroy, :component, restricted_rsrc: context[:component]&.participatory_space) },
          -> { same_department_permission_for?(requested_action, :admin, :publish, :component, restricted_rsrc: context[:component]&.participatory_space) },
          -> { same_department_permission_for?(requested_action, :admin, :unpublish, :component, restricted_rsrc: context[:component]&.participatory_space) },
          -> { same_department_permission_for?(requested_action, :admin, :export, :component_data, restricted_rsrc: context[:component]&.participatory_space) },
          # TRASH (soft delete, restore and trash listing)
          # The processes view checks the `:process` subject but the controller enforces `:participatory_process`.
          -> { permission_for?(requested_action, :admin, :manage_trash, :process) },
          -> { permission_for?(requested_action, :admin, :manage_trash, :participatory_process) },
          -> { trash_permission_for?(requested_action, :process) },
          -> { trash_permission_for?(requested_action, :participatory_process) },
          -> { trash_link_permission_for?(requested_action, :process) },
          -> { trash_link_permission_for?(requested_action, :assembly) },
          -> { trash_link_permission_for?(requested_action, :conference) },
          -> { permission_for?(requested_action, :admin, :manage_trash, :assembly) },
          -> { trash_permission_for?(requested_action, :assembly) },
          -> { same_department_permission_for?(requested_action, :admin, :manage_trash, :component, restricted_rsrc: context[:current_participatory_space]) },
          -> { trash_permission_for?(requested_action, :component) },
          # TAXONOMIES
          -> { permission_for?(requested_action, :admin, :read, :taxonomy) },
          -> { permission_for?(requested_action, :admin, :create, :taxonomy) },
          -> { same_department_permission_for?(requested_action, :admin, :update, :taxonomy, restricted_rsrc: context[:taxonomy]&.participatory_space) },
          -> { same_department_permission_for?(requested_action, :admin, :destroy, :taxonomy, restricted_rsrc: context[:taxonomy]&.participatory_space) },
          # ATTACHMENT COLLECTIONS
          -> { permission_for?(requested_action, :admin, :read, :attachment_collection) },
          -> { permission_for?(requested_action, :admin, :create, :attachment_collection) },
          -> { same_department_permission_for?(requested_action, :admin, :read, :attachment_collection, restricted_rsrc: context[:attachment_collection]&.collection_for) },
          -> { same_department_permission_for?(requested_action, :admin, :update, :attachment_collection, restricted_rsrc: context[:attachment_collection]&.collection_for) },
          -> { same_department_permission_for?(requested_action, :admin, :destroy, :attachment_collection, restricted_rsrc: context[:attachment_collection]&.collection_for) },
          # ATTACHMENTS
          -> { permission_for?(requested_action, :admin, :read, :attachment) },
          -> { permission_for?(requested_action, :admin, :create, :attachment) },
          -> { same_department_permission_for?(requested_action, :admin, :update, :attachment, restricted_rsrc: context[:attachment]&.attached_to) },
          -> { same_department_permission_for?(requested_action, :admin, :destroy, :attachment, restricted_rsrc: context[:attachment]&.attached_to) },
          # INVITE PROCESS ADMIN: USER ROLES
          -> { permission_for?(requested_action, :admin, :index, :process_user_role) },
          -> { permission_for?(requested_action, :admin, :read, :process_user_role) },
          -> { permission_for?(requested_action, :admin, :create, :process_user_role) },
          -> { permission_for?(requested_action, :admin, :update, :process_user_role) },
          -> { permission_for?(requested_action, :admin, :invite, :process_user_role) },
          -> { permission_for?(requested_action, :admin, :destroy, :process_user_role) },
          # SPACE PRIVATE USERS
          -> { permission_for?(requested_action, :admin, :read, :space_private_user) && current_space_private? },
          -> { permission_for?(requested_action, :admin, :create, :space_private_user) },
          -> { same_department_permission_for?(requested_action, :admin, :update, :space_private_user, restricted_rsrc: context[:private_user]&.privatable_to) },
          -> { same_department_permission_for?(requested_action, :admin, :destroy, :space_private_user, restricted_rsrc: context[:private_user]&.privatable_to) },
          -> { same_department_permission_for?(requested_action, :admin, :invite, :space_private_user, restricted_rsrc: context[:private_user]&.privatable_to) },
          # MODERATIONS
          -> { permission_for?(requested_action, :admin, :read, :moderation) },
          -> { permission_for?(requested_action, :admin, :unreport, :moderation) },
          -> { permission_for?(requested_action, :admin, :hide, :moderation) },
          -> { permission_for?(requested_action, :admin, :unhide, :moderation) },

          # ASSEMBLIES
          -> { permission_for?(requested_action, :admin, :enter, :space_area, space_name: :assemblies) },
          -> { permission_for?(requested_action, :admin, :read, :assembly_list) },
          -> { permission_for?(requested_action, :admin, :create, :assembly) },
          -> { same_department_permission_for?(requested_action, :admin, :update, :assembly, restricted_rsrc: context[:assembly]) },
          -> { same_department_permission_for?(requested_action, :admin, :publish, :assembly, restricted_rsrc: context[:assembly]) },
          -> { same_department_permission_for?(requested_action, :admin, :unpublish, :assembly, restricted_rsrc: context[:assembly]) },
          -> { same_department_permission_for?(requested_action, :admin, :export, :assembly, restricted_rsrc: context[:assembly]) },
          -> { same_department_permission_for?(requested_action, :admin, :preview, :assembly, restricted_rsrc: context[:assembly]) },
          # "Duplicate" in the actions menu. The duplicates controller only enforces `:create, :assembly`, already allowed.
          -> { same_department_permission_for?(requested_action, :admin, :duplicate, :assembly, restricted_rsrc: context[:assembly]) },
          -> { permission_for?(requested_action, :admin, :import, :assembly) },
          # Assemly Admin: USER ROLES
          -> { permission_for?(requested_action, :admin, :index, :assembly_user_role) },
          -> { permission_for?(requested_action, :admin, :read, :assembly_user_role) },
          -> { permission_for?(requested_action, :admin, :create, :assembly_user_role) },
          -> { permission_for?(requested_action, :admin, :update, :assembly_user_role) },
          -> { permission_for?(requested_action, :admin, :invite, :assembly_user_role) },
          -> { permission_for?(requested_action, :admin, :destroy, :assembly_user_role) },

          # Assembly Members
          -> { same_department_permission_for?(requested_action, :admin, :read, :assembly_member, restricted_rsrc: context[:assembly]) },
          -> { permission_for?(requested_action, :admin, :index, :assembly_member) },
          -> { permission_for?(requested_action, :admin, :create, :assembly_member) },
          -> { permission_for?(requested_action, :admin, :update, :assembly_member) },
          -> { permission_for?(requested_action, :admin, :destroy, :assembly_member) },
          # other assembly_member permissions are setted via Decidim::Assemblies::AssembliesWithUserRole decorator

          # NEWSLETTER
          -> { permission_for?(requested_action, :admin, :index, :newsletter) },
          -> { permission_for?(requested_action, :admin, :read, :newsletter) },
          -> { permission_for?(requested_action, :admin, :create, :newsletter) },
          -> { same_department_permission_for?(requested_action, :admin, :update, :newsletter, restricted_rsrc: context[:newsletter]) },
          -> { same_department_permission_for?(requested_action, :admin, :destroy, :newsletter, restricted_rsrc: context[:newsletter]) },

          # CONFERENCES (use department for categorization, no department restriction for department_admins)
          -> { permission_for?(requested_action, :admin, :enter, :space_area, space_name: :conferences) },
          -> { permission_for?(requested_action, :admin, :read, :conference_list) },
          -> { permission_for?(requested_action, :admin, :create, :conference) },
          -> { permission_for?(requested_action, :admin, :preview, :conference) },
          -> { permission_for?(requested_action, :admin, :update, :conference) },
          # Conference trash: the core shows the trash link only to users who can read conferences
          -> { permission_for?(requested_action, :admin, :read, :conference) },
          -> { trash_permission_for?(requested_action, :conference, same_department: false) },
          -> { permission_for?(requested_action, :admin, :manage_trash, :conference) },
          -> { permission_for?(requested_action, :admin, :publish, :conference) },
          -> { permission_for?(requested_action, :admin, :send_diplomas, :conference) },
          # Conference registrations
          -> { permission_for?(requested_action, :admin, :read_conference_registrations, :conference) },
          -> { permission_for?(requested_action, :admin, :export_conference_registrations, :conference) },
          -> { permission_for?(requested_action, :admin, :read, :conference_registration) },
          -> { permission_for?(requested_action, :admin, :confirm, :conference_registration) },
          # Conference Admin: USER ROLES
          -> { permission_for?(requested_action, :admin, :index, :conference_user_role) },
          -> { permission_for?(requested_action, :admin, :read, :conference_user_role) },
          -> { permission_for?(requested_action, :admin, :create, :conference_user_role) },
          -> { permission_for?(requested_action, :admin, :update, :conference_user_role) },
          -> { permission_for?(requested_action, :admin, :invite, :conference_user_role) },
          -> { permission_for?(requested_action, :admin, :destroy, :conference_user_role) },

          # SHARE TOKENS ("Share" in the actions menu of processes and assemblies, and its management page)
          -> { same_department_permission_for?(requested_action, :admin, :read, :share_token, restricted_rsrc: context[:current_participatory_space]) },
          -> { same_department_permission_for?(requested_action, :admin, :create, :share_token, restricted_rsrc: context[:current_participatory_space]) },
          -> { same_department_permission_for?(requested_action, :admin, :update, :share_token, restricted_rsrc: context[:current_participatory_space]) },
          -> { same_department_permission_for?(requested_action, :admin, :destroy, :share_token, restricted_rsrc: context[:current_participatory_space]) },

          # EXPORT SPACE (shared controller action used by processes, assemblies and conferences)
          -> { same_department_permission_for?(requested_action, :admin, :create, :export_space, restricted_rsrc: context[:participatory_space]) },

          # USERS ADMINISTRATORS
          -> { permission_for?(requested_action, :admin, :enter, :space_area, space_name: :users) },
          -> { permission_for?(requested_action, :admin, :read, :admin_user) },
          -> { permission_for?(requested_action, :admin, :create, :admin_user) },
          -> { permission_for?(requested_action, :admin, :read, :managed_user) },
          # USERS PARTICIPANTS
          -> { permission_for?(requested_action, :admin, :index, :officialization) },
          -> { permission_for?(requested_action, :admin, :read, :officialization) },
          -> { permission_for?(requested_action, :admin, :create, :officialization) },
        ]
        default_checks.any?(&:call) || any_configurable_check?(requested_action)
      end

      def department_permission?(requested_action)
        [:read, :create, :update, :destroy].any? do |action|
          permission_for?(requested_action, :admin, action, :department)
        end
      end

      def any_configurable_check?(requested_action)
        configurable_checks.any? do |check|
          check = check.entries.first
          method = check.first
          args = check.last
          next unless [:permission_for?, :same_department_permission_for?, :same_area_permission_for?].include?(method)

          send(method, requested_action, *args)
        end
      end

      ALLOWED_SPACES = ["Decidim::ParticipatoryProcess", "Decidim::Assembly", "Decidim::Conference"].freeze
      def permission_for_current_space?(permission_action)
        has = permission_for?(permission_action, :admin, :read, :participatory_space)
        has ||= permission_for?(permission_action, :public, :read, :participatory_space)
        has &&= ALLOWED_SPACES.include?(context[:current_participatory_space].class.name)
        has
      end

      # Soft delete only non deleted resources and restore only deleted ones, as Decidim::Admin::Permissions does.
      # Conferences are not restricted by department, so they pass `same_department: false`.
      def trash_permission_for?(requested_action, subject, same_department: true)
        resource = context[:trashable_deleted_resource]
        return false unless resource.respond_to?(:deleted?)

        # Components are checked against their space, so a space without department does not grant access.
        restricted_rsrc = resource.try(:participatory_space) || resource
        allowed_for = lambda do |action|
          if same_department
            same_department_permission_for?(requested_action, :admin, action, subject, restricted_rsrc:)
          else
            permission_for?(requested_action, :admin, action, subject)
          end
        end

        if allowed_for.call(:soft_delete)
          !resource.deleted?
        elsif allowed_for.call(:restore)
          resource.deleted?
        else
          false
        end
      end

      # The "View deleted ..." link in the spaces index checks `:read` with the listed collection as
      # `trashable_deleted_resource`. Only allowed for that case, not to read any single space.
      # The trash listing is already filtered by the user's departments.
      def trash_link_permission_for?(requested_action, subject)
        return false unless permission_for?(requested_action, :admin, :read, subject)

        resource = context[:trashable_deleted_resource]
        resource.is_a?(ActiveRecord::Relation) || resource.is_a?(Array)
      end

      # Private users (members) only make sense in private spaces, as in Decidim's own space permissions.
      def current_space_private?
        context[:current_participatory_space].try(:private_space?) == true
      end

      # Does user have permission for the specified scope/action/subject?
      def permission_for?(requested_action, scope, action, subject, expected_context = {})
        same_action?(requested_action, scope, action, subject, expected_context)
      end

      # Does user have permission for the specified scope/action/subject?
      # Also check if the resource has the same department as the current user.
      # Used for processes, assemblies, and newsletters.
      def same_department_permission_for?(requested_action, scope, action, subject, restricted_rsrc:)
        if restricted_rsrc.respond_to?(:department) || restricted_rsrc.nil?
          is = same_action?(requested_action, scope, action, subject)
          is &&= in_same_department?(restricted_rsrc)
          is
        elsif restricted_rsrc.try(:participatory_space).try(:department).present?
          same_department_permission_for?(requested_action, scope, action, subject, restricted_rsrc: restricted_rsrc.try(:participatory_space))
        else
          permission_for?(requested_action, scope, action, subject)
        end
      end

      # Does user have permission for the specified scope/action/subject?
      # Also check if the resource has the same area as the current user.
      # Used for conferences (which still use areas).
      def same_area_permission_for?(requested_action, scope, action, subject, restricted_rsrc:)
        if restricted_rsrc.respond_to?(:area) || restricted_rsrc.nil?
          is = same_action?(requested_action, scope, action, subject)
          is &&= in_same_area?(restricted_rsrc)
          is
        elsif restricted_rsrc.try(:participatory_space).try(:area).present?
          same_area_permission_for?(requested_action, scope, action, subject, restricted_rsrc: restricted_rsrc.try(:participatory_space))
        else
          permission_for?(requested_action, scope, action, subject)
        end
      end

      # Is current action requesting permissions for the specified scope/action/subject?
      def same_action?(requested_action, scope, action, subject, expected_context = {})
        is = requested_action.matches?(scope, action, subject)
        expected_context.each_pair do |key, expected_value|
          is &&= (context.try(:[], key) == expected_value)
        end
        is
      end

      def in_same_department?(resource)
        user.departments.include? resource&.department
      end

      def in_same_area?(resource)
        user.areas.include? resource&.area
      end
    end
  end
end
