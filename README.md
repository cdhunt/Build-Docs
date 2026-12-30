# Build-Docs

A PowerShell module that builds Markdown documentation from command help.

[![Build](https://github.com/cdhunt/Build-Docs/actions/workflows/powershell.yml/badge.svg?branch=main)](https://github.com/cdhunt/Build-Docs/actions/workflows/powershell.yml)
[![PowerShell Gallery](https://img.shields.io/powershellgallery/v/Build-Docs)](https://www.powershellgallery.com/packages/Build-Docs)
[![Downloads](https://img.shields.io/powershellgallery/dt/Build-Docs)](https://www.powershellgallery.com/packages/Build-Docs)

## Install

```powershell
Install-PSResource Build-Docs
```

Works in Windows PowerShell 5.1 and in PowerShell 7. In Windows PowerShell, use `Install-Module Build-Docs` if `Install-PSResource` is not available.

## Documentation

The [documentation](docs/README.md) has a page for every command.

## Getting started

This module will walk the properties and help for each command in a given module and add a `.ToMD()` ScriptMethod that applies some opinionated markdown formatting.
This is entirely based on the output of [Get-Help](https://learn.microsoft.com/powershell/module/microsoft.powershell.core/get-help), so the help data can be XML-based or comment-based.

This module adds the `.ToMD()` method to the following command help properties.
Only properties that are defined are rendered into markdown so there are no empty sections.

- `Description`
- `ParameterSet` _(each)_: Adds an H3 header for each parameter set which contains an unordered list of parameters.
- `Example` _(each)_: All of the text before an empty newline is considered part of the code and will be fenced in a code block. Text after an empty newline is considered the Remarks.
- `Link` _(each)_: Formatted as a link. If the link text is an existing command in the module it will link to `{commandname}.md`.
- `Note`
- `Output`

## Example

This generates all the files in `docs`. To do this as part of a build, use the `Docs` task of [bob.builder](https://github.com/cdhunt/bob/blob/main/builder/readme.md).

```powershell
$help = Get-HelpModuleData $module

# docs/README.md
$help | New-HelpDoc |
Add-ModuleProperty Name -H1 |
Add-ModuleProperty Description |
Add-HelpDocText "Commands" -H2 |
Add-ModuleCommand -AsLinks |
Out-HelpDoc -Path 'docs/README.md'

# Individual Commands
foreach ($command in $help.Commands) {
    $name = $command.Name
    $doc = New-HelpDoc -HelpModuleData $help
    $doc.Text = $command.ToMD()
    $doc | Out-HelpDoc -Path "docs/$name.md"
}
```

## Build

```powershell
./build.ps1 Build, Test
```

The module is in `publish/Build-Docs`. The build needs PowerShell 7.6 or later. `./build.ps1 Test -TestShell powershell` runs the tests in Windows PowerShell 5.1. The build uses [bob.builder](https://github.com/cdhunt/bob/blob/main/builder/readme.md), and installs it if it is missing.

## Changelog and license

See the [changelog](Changelog.md) for the changes in each version. Licensed under the [Apache License 2.0](LICENSE).
