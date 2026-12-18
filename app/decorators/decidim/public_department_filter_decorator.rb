# frozen_string_literal: true

module Decidim::PublicDepartmentFilterDecorator
  FILTER = :decidim_department_admin_department_id_eq

  def self.decorate
    [
      Decidim::ParticipatoryProcesses::ParticipatoryProcessesController,
      Decidim::Assemblies::AssembliesController,
    ].each { |controller| controller.prepend(self) }
  end

  private

  def default_filter_params
    super.merge(FILTER => nil)
  end
end

Decidim::PublicDepartmentFilterDecorator.decorate
