# frozen_string_literal: true

module Decidim::ParticipatoryProcesses::UpdateParticipatoryProcessDecorator
  # Forces the Department of the user if it is a department_admin user.
  def self.decorate
    Decidim::ParticipatoryProcesses::Admin::UpdateParticipatoryProcess.class_eval do
      fetch_form_attributes :title, :subtitle, :weight, :slug, :promoted,
                            :taxonomizations, :private_space, :developer_group, :local_area,
                            :target, :participatory_scope, :participatory_structure,
                            :meta_scope, :start_date, :end_date, :participatory_process_group,
                            :announcement, :decidim_department_admin_department_id

      protected

      def run_before_hooks
        author = form.current_user
        form.decidim_department_admin_department_id = author.departments.first.id if author.department_admin?
      end
    end
  end
end

Decidim::ParticipatoryProcesses::UpdateParticipatoryProcessDecorator.decorate
