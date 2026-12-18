# frozen_string_literal: true

module Decidim::PublicDepartmentFilterHelperDecorator
  def self.decorate
    [
      Decidim::ParticipatoryProcesses::ParticipatoryProcessHelper,
      Decidim::Assemblies::FilterAssembliesHelper,
    ].each { |helper| helper.prepend(self) }
  end

  def filter_sections
    departments = Decidim::DepartmentAdmin::Department.where(organization: current_organization)
                                                      .sort_by { |department| I18n.transliterate(translated_attribute(department.name).to_s).downcase }
    return super if departments.empty?

    options = departments.map { |department| [department.id, translated_attribute(department.name)] }
    options.unshift(["", t("decidim.core.application_helper.filter_scope_values.all")])
    super + [{
      method: Decidim::PublicDepartmentFilterDecorator::FILTER,
      collection: options,
      label: t("decidim.department_admin.department"),
      id: "department",
    }]
  end
end

Decidim::PublicDepartmentFilterHelperDecorator.decorate
