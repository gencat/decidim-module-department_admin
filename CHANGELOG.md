# Changelog
Following Semantic Versioning 2.

## next version:

## Version 0.13.1 (PATCH)
- Fix: Show the "Edit" button to department admins in the front end of processes and assemblies of their department, and of conferences.
- Fix: Department admins can soft delete, restore and manage the trash of unpublished processes, assemblies and components of their department.
- Fix: Show the "Share", "Duplicate" and "Preview" actions to department admins in processes and assemblies of their department.

## Version 0.13.0 (MINOR)
- Add a "Department" option to the "Filter" dropdown of the participatory processes and assemblies admin lists. Organization admins get all the departments of the organization and department admins only their own ones. The option is hidden when there are no departments available.

## Version 0.12.0 (MINOR)
- Upgrade Decidim to v0.31
- Upgrade Node to 22.23.4

## Version 0.11.1 (PATCH)
- Fix: Department admins can access the process admins (user roles) section.
- Fix: Show the "Members" / "Private participants" menu item to department admins only when the process or assembly is private.
- Fix: Department admins can filter and sort processes and assemblies in the admin by private/public, published/unpublished and process group.
- Upgrade Decidim to v0.30.9

## Version 0.11.0 (MINOR)
- Upgrade Decidim to v0.30
- Upgrade Ruby to 3.3.4
- Upgrade Node to 18.17.1

## Version 0.10.2 (MINOR)
- Add original hashes to overrides without original hash.

## Version 0.10.1 (PATCH)
- Fix: Select the existing area_id by default when editing a participatory process if the logged user is an admin

## Version 0.10.0 (MINOR)
- Changes in input area for processes and assemblies admin form. Now this input is setting by default with department admin area.

## Version 0.9.0 (MINOR)
- Upgrade Ruby to 3.2.9
- Upgrade Decidim to v0.29
- Upgrade CI actions

## Version 0.8.1 (MINOR)
- Fix: Use prepend instead of overriding to apply Lib::Decidim::ParticipatorySpaceResourceableDecorator.

## Version 0.8.0 (MINOR)
- Upgrade Decidim to v0.28
- Upgrade Ruby to 3.1.1

## Version 0.7.2 (PATCH)
- Fix: Use prepend instead of overriding to apply Lib::Decidim::ParticipatorySpaceResourceableDecorator

## Version 0.7.1 (PATCH)
- Fix Zeitwerk errors with decorators

## Version 0.7.0 (MINOR)
- Increase minimum Decidim version to v0.27.6
- Upgrade Ruby to 3.0.7
- Upgrade Node to 16.9.1

## Version 0.6.0 (MINOR)
- Fix some decorators for Zeitwerk

## Version 0.5.0 (MINOR)
- Increase minimum Decidim version to v0.26.2
- Upgrade Ruby to 2.7.5

## Version 0.4.3 (MINOR)
- Increase minimum Decidim version to v0.25.2

## Version 0.4.2 (MINOR)
- Add compatibility with new permissions in Decidim 0.24 for Assemblies views.
- Fix: condition in AssemblyControllerDecorator doesn't take into account when the user is an assembly admin.

## Version 0.4.1 (MINOR)
- Fix: Select only assemblies with same area when is a deparment admin 

## Version 0.4.0 (MAJOR)
- Rename module to decidim-module-department_admin
- I18N: Add czech language (#48)
- Doc: correct how to install the module in the README

## Version 0.3.4 (PATCH)
- Check if decidim-conferences is defined in a more reliable way

## Version 0.3.3 (PATCH)
- Fix: Department admin on "millora visualització rols" when the user was in table department_admin_areas and has no role "department_admin" it shows like if it was a department_admin

## Version 0.3.2 (PATCH)
- Fix: Rename association to not override the one defined in Decidim::HasPrivateUsers

## Version 0.3.1 (MINOR)
- Fixes
- Add new rubocop cops automatically

## Version 0.3.0 (PATCH)
- Increase minimum Decidim version to v0.24.2

## Version 0.2.1 (PATCH)
- Fix: Rename association to not override the one defined in Decidim::HasPrivateUsers

## Version 0.2.0 (MINOR)
- Allow to perform all actions in Conferences (decidim-conferences).
- Allow to perform some actions in Participants (decidim-participants).
- Increase minimum Decidim version to v0.23
- Fix polymorphic error in redirect or link_to. In order to do that,
  strings are changed by symbols. [CVE-2021-22885](https://github.com/advisories/GHSA-hjg4-8q5f-x6fm)

## Version 0.1.0 (MINOR)
- Increase minimum Decidim version to v0.22
- Add some documentation regarding the invitation of admins.
- Fix do not require an area to exist to invite new admins.
- Introduce CI via GitHub Actions (update test suite)

## Version 0.0.16 (MINOR)
- A user can only belong to one single department. [\#30](https://github.com/gencat/decidim-department-admin/pull/30)
- When a department_admin is promoted to admin, she looses the role and the department. [\#30](https://github.com/gencat/decidim-department-admin/pull/30)

## Version 0.0.15 (PATCH)
- Fix admin user profile's detail view [\#28](https://github.com/gencat/decidim-department-admin/pull/28)

## Version 0.0.14 (MINOR)
- Role visualization in backoffice [\#26](https://github.com/gencat/decidim-department-admin/pull/26)

## Version 0.0.13 (PATCH)
- Fix space user roles permissions that were shadowed by department_admin [\#27](https://github.com/gencat/decidim-department-admin/pull/27)

## Version 0.0.12 (PATCH)
- FIX: Change method name: `organization_assemblies` to `collection`.
- Make gem compatible with Decidim >= v0.21.0.

## Version 0.0.11 (PATCH)
- Add :index permission for department_admins to add assembly administrators (assembly_user_role).

## Version 0.0.10 (PATCH)
- Take into account when attaching documents to Meetings or other resources w/o area.

## Version 0.0.9 (PATCH)
- Add permission for department_admins to add assembly administrators (assembly_user_role).

## Version 0.0.8 (MINOR)
- Add permission for department_admins to export components.

## Version 0.0.7 (MINOR)
- Fix Newsletters query. In admin newsletter list, filter newsletters only with same area/department than current user.

## Version 0.0.6 (MINOR)
- Add a search field in admins index.

## Version 0.0.5 (PATCH)
- [REFACTOR] Use new `Decidim.user_roles` config_accessor for `Decidim::User` roles.

## Version 0.0.4 (MINOR)
- Add an area/department column in admins index.

## Version 0.0.3 (MINOR)
- REFACTOR: Hack Decidim::User::ROLES.freeze to be able to not overwrite Decidim::User::ROLES, which causes many dependency loading order problems, instead it adds department_admin role to the list.
- FIX: Add pending permissions so that department_admin can invite process admins.
- FIX: Add pending permissions so that department_admin can manage assembly members.

## Version 0.0.2 (MINOR)
- Remove component declaration for department_admin. (#10)

## Version 0.0.1 (MAJOR)
- Initial version.
