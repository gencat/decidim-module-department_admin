# frozen_string_literal: true

module Decidim::InviteUserFormDecorator
  #
  # This decorator adds the attribute department_id to the InviteUserForm and
  # extends it with utility methods for the view and command.
  #
  def self.decorate
    return if Decidim::InviteUserForm.ancestors.include?(self)

    Decidim::InviteUserForm.class_eval do
      attribute :decidim_department_admin_department_id, Integer

      validate :role_allowed_for_inviter
      validate :department_allowed_for_inviter
    end
    Decidim::InviteUserForm.prepend(self)
  end

  def available_roles_for_select
    return super unless department_admin_inviter?

    Decidim::User::Roles.all.select { |n| n == "department_admin" }.map do |role|
      [
        I18n.t("models.user.fields.roles.#{role}", scope: "decidim.admin"),
        role,
      ]
    end
  end

  # called from the view
  def available_departments_for_select
    if department_admin_inviter?
      inviter.departments.map { |d| [d.translated_name, d.id] }
    else
      Decidim::DepartmentAdmin::Department
        .where(decidim_organization_id: organization.id)
        .map { |d| [d.translated_name, d.id] }
    end
  end

  # called from the command
  # returns the selected Decidim::DepartmentAdmin::Department instance.
  def selected_department
    return if decidim_department_admin_department_id.blank? || organization.blank?

    Decidim::DepartmentAdmin::Department.find_by(
      id: decidim_department_admin_department_id,
      decidim_organization_id: organization.id
    )
  end

  private

  def inviter
    current_user || invited_by
  end

  def department_admin_inviter?
    inviter.try(:department_admin?) && !inviter.try(:admin?)
  end

  def role_allowed_for_inviter
    return unless department_admin_inviter?
    return if role.blank? || role == "department_admin"

    errors.add(:role, :inclusion)
  end

  def department_allowed_for_inviter
    return unless role == "department_admin"
    return if decidim_department_admin_department_id.blank?
    return if selected_department.present? && (!department_admin_inviter? || inviter.departments.include?(selected_department))

    errors.add(:decidim_department_admin_department_id, :inclusion)
  end
end

Decidim::InviteUserFormDecorator.decorate
