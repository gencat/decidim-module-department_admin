# frozen_string_literal: true

module Decidim::InviteUserDecorator
  #
  # This decorator overwrites how InviteUser performs the invitation by associating the department to the user.
  #
  def self.decorate
    Decidim::InviteUser.prepend(self)
  end

  private #---------------------------------------------------------

  def update_user
    add_selected_department_to(user)
    clear_department_admin_role if admin_role?
    super
  end

  def invite_user
    @user = Decidim::User.new(
      name: form.name,
      email: form.email.downcase,
      nickname: Decidim::UserBaseEntity.nicknamize(form.name, form.organization.id),
      organization: form.organization,
      admin: admin_role?,
      roles: admin_role? ? [] : [form.try(:role)].compact
    )
    add_selected_department_to(@user)
    @user.invite!(
      form.invited_by,
      invitation_instructions: form.invitation_instructions
    )
  end

  def add_selected_department_to(user)
    return unless form.try(:role) == "department_admin"

    if department_admin_inviter?
      department = selected_department_for_department_admin
      user.departments << department if department.present? && user.departments.exclude?(department)
    elsif form.try(:selected_department).present?
      user.departments.clear
      user.departments << form.selected_department
    end
  end

  def selected_department_for_department_admin
    selected = form.try(:selected_department)
    return selected if selected.present? && inviter.departments.include?(selected)

    inviter.departments.first
  end

  def inviter
    form.try(:current_user) || form.try(:invited_by)
  end

  def department_admin_inviter?
    inviter.try(:department_admin?) && !inviter.try(:admin?)
  end

  def admin_role?
    form.try(:role) == "admin"
  end

  def clear_department_admin_role
    user.departments.clear
    user.roles.delete("department_admin")
  end
end

Decidim::InviteUserDecorator.decorate
