#! /usr/bin/pwsh
#Requires -Version 7.6

<#
.SYNOPSIS
    Builds, tests and publishes Build-Docs with bob.builder.
.EXAMPLE
    ./build.ps1 Build, Test
#>
[CmdletBinding()]
param (
    # Version, Changelog, Module, Clean, Build, Test, Docs or Publish
    [Parameter(Position = 0)]
    [string[]] $Target = 'Build',

    # The default comes from nbgv, if it is installed
    [version] $Version,

    [string] $Prerelease,

    # Test or publish the module in publish/, instead of assembling it
    [switch] $Prebuilt,

    # Runs the tests in another shell: powershell for Windows PowerShell 5.1
    [string] $TestShell,

    [string] $Progress = 'Auto'
)

if (!(Get-Module bob.builder -ListAvailable | Where-Object { $_.Version -ge '1.1' -and $_.Version -lt '2.0' })) {
    Install-PSResource -Name bob.builder -Version '[1.1,2.0)' -Repository PSGallery -TrustRepository
}
Import-Module bob.builder -MinimumVersion 1.1 -MaximumVersion 1.999.999

$PSBoundParameters.Remove('Target') | Out-Null
Invoke-ModuleBuild $Target @PSBoundParameters -Changelog Changelog.md -Settings @{
    Name     = 'Build-Docs'
    Docs     = 'docs'
    Manifest = @{
        Author               = 'Chris Hunt'
        CompanyName          = 'Chris Hunt'
        Copyright            = '(c) Chris Hunt. All rights reserved.'
        CompatiblePSEditions = 'Desktop', 'Core'
        Description          = 'Helper for building markdown docs from PowerShell Command Help.'
        GUID                 = 'c03aab87-384b-400f-88ac-c0d1ed494e66'
        LicenseUri           = 'https://github.com/cdhunt/Build-Docs/blob/main/LICENSE'
        PowerShellVersion    = '5.1'
        ProjectUri           = 'https://github.com/cdhunt/Build-Docs'
        Tags                 = 'development'
        CmdletsToExport      = @()
        VariablesToExport    = @()
        AliasesToExport      = @()
    }
} -Tasks {
    # The standard task installs Build-Docs from the PowerShell Gallery. This module documents itself with the new build.
    Task Docs {
        Import-Module ($using:Module).FullName
        $help = Get-HelpModuleData Build-Docs
        $null = New-Item docs -ItemType Directory

        $help | New-HelpDoc |
            Add-ModuleProperty Name -H1 |
            Add-ModuleProperty Description |
            Add-HelpDocText 'Commands' -H2 |
            Add-ModuleCommand -AsLinks |
            Out-HelpDoc -Path "$PWD/docs/README.md"

        foreach ($command in $help.Commands) {
            $doc = New-HelpDoc -HelpModuleData $help
            $doc.Text = $command.ToMD()
            $doc | Out-HelpDoc -Path "$PWD/docs/$($command.Name).md"
        }
        Export-TaskItem docs/* docs
    }
}
