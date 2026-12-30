# Changelog

<!-- The section for the current version becomes the release notes on the PowerShell Gallery. -->

## v0.2.1

- Feature: Compiled modules are supported. Before, `Get-HelpModuleData` returned only the functions of a module, not its cmdlets.
- Feature: `Get-Help` output can be piped to `Get-HelpCommandData`.
- Fix: Notes, links and outputs were missing in Windows PowerShell 5.1.
- Fix: Links with a title and an address were missing.
- Fix: `Out-HelpDoc` accepts a path without an extension, and no longer changes the names of directories.
- Fix: `Out-HelpDoc` always writes UTF-8 without a byte order mark. In Windows PowerShell 5.1, other characters than ASCII were damaged.
- Fix: `Get-HelpCommandData -HelpSource` returns the name of the command or script.
- Fix: The syntax of a parameter set shows optional instead of mandatory parameters in brackets.

## v0.2.0

- Feature: `Get-HelpCommandData -HelpSource` accepts the output of `Get-Help`, for example for a script file.
- Fix: Placeholder text for missing help.
