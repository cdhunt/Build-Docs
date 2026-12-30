BeforeDiscovery {
    # Known bug: in Windows PowerShell, the notes, links and outputs are missing. The module checks the Count of a single
    # object, which only PowerShell 7 supports.
    $missingInWindowsPowerShell = $PSVersionTable.PSVersion.Major -lt 6
}

BeforeAll {
    Import-Module "$PSScriptRoot/../publish/Build-Docs" -Force
    # The module reads the help of a loaded module
    Import-Module "$PSScriptRoot/Sample/Sample.psd1" -Force -Global
    $help = Get-HelpModuleData Sample
    $get = $help.Commands | Where-Object Name -EQ 'Get-Sample'
    $set = $help.Commands | Where-Object Name -EQ 'Set-Sample'

    function Join-Markdown($Lines) { ($Lines -join "`n").Replace("`r`n", "`n") }
}

AfterAll {
    Remove-Module Sample, Build-Docs -ErrorAction Ignore
}

Describe 'Module' {
    It 'exports only the public functions' {
        (Get-Command -Module Build-Docs).Name | Sort-Object | Should -Be (
            'Add-HelpDocText', 'Add-ModuleCommand', 'Add-ModuleProperty', 'Get-HelpCommandData', 'Get-HelpModuleData', 'New-HelpDoc', 'Out-HelpDoc')
    }
}

Describe 'Get-HelpModuleData' {
    It 'returns the properties of the module' {
        $help.Name | Should -Be 'Sample'
        $help.Author | Should -Be 'Test Author'
        $help.Description | Should -Be 'A module for the tests.'
        $help.Version | Should -Be '1.2.3'
    }

    It 'returns the help of every function' {
        $help.Commands.Name | Sort-Object | Should -Be 'Get-Sample', 'Set-Sample'
    }

    It 'converts to a list of links' {
        $markdown = Join-Markdown $help.ToMD()
        $markdown | Should -Match '(?m)^# Sample$'
        $markdown | Should -Match '(?m)^- \[Get-Sample\]\(Get-Sample\.md\) Gets a sample\.$'
    }
}

Describe 'Get-HelpCommandData' {
    It 'returns the text of the help' {
        $get.Synopsis | Should -Be 'Gets a sample.'
        $get.Description | Should -Be 'Gets a sample by its name.'
    }

    It 'returns the notes and outputs' -Skip:$missingInWindowsPowerShell {
        $get.Note.Text | Should -Be 'A note about samples.'
        $get.Output.Type | Should -Be 'System.String'
    }

    It 'returns each parameter set' {
        $get.ParameterSet.Count | Should -Be 2
        $name = $get.ParameterSet.Parameter | Where-Object Name -EQ 'Name'
        $name.Type | Should -Be 'String'
        $name.Description | Should -Be 'The name of the sample.'
        $name.Attributes | Should -Be 'Mandatory', 'ValueFromPipeline'
        $all = $get.ParameterSet.Parameter | Where-Object Name -EQ 'All'
        $all.Type | Should -Be 'Switch'
        $all.Attributes | Should -BeNullOrEmpty
    }

    It 'returns each example' {
        $get.Example.Number | Should -Be 1, 2
        $get.Example[0].Code | Should -Be 'Get-Sample -Name One'
        $get.Example[0].Remarks | Should -Be 'Gets the sample One.'
    }

    It 'converts parameters and examples to Markdown' {
        $markdown = Join-Markdown $get.ToMD()
        $markdown | Should -Match '(?m)^# Get-Sample$'
        $markdown | Should -Match '(?m)^### Parameter Set 2$'
        $markdown | Should -Match '(?m)^- `\[String\]` \*\*Name\*\* _The name of the sample\._ Mandatory, ValueFromPipeline$'
        $markdown | Should -Match '```powershell\nGet-Sample -Name One\n```'
    }

    It 'converts every section to Markdown' -Skip:$missingInWindowsPowerShell {
        $markdown = Join-Markdown $get.ToMD()
        [regex]::Matches($markdown, '(?m)^## (\w+)$') | ForEach-Object { $_.Groups[1].Value } |
            Should -Be 'Parameters', 'Examples', 'Links', 'Notes', 'Outputs'
        $markdown | Should -Match '(?m)^A note about samples\.$'
        $markdown | Should -Match '(?m)^- `System\.String`'
    }

    It 'links to commands of the module and to web pages' -Skip:$missingInWindowsPowerShell {
        $markdown = Join-Markdown $get.Link.ToMD()
        $markdown | Should -Be "- [Set-Sample](Set-Sample.md)`n- [https://example.com/samples](https://example.com/samples)"
    }

    It 'leaves out sections without help' {
        $markdown = Join-Markdown $set.ToMD()
        $markdown | Should -Match '_Parameter help description_'
        $markdown | Should -Not -Match '## (Examples|Links|Notes)'
    }

    It 'reads one command by name' {
        (Get-HelpCommandData Get-Sample).Synopsis | Should -Be 'Gets a sample.'
    }

    It 'reads the output of Get-Help for a script' {
        $script = Join-Path $TestDrive 'script.ps1'
        Set-Content $script "<#`n.SYNOPSIS`n    A script.`n#>`nparam([string]`$Path)"
        $data = Get-HelpCommandData -HelpSource (Get-Help $script)
        $data.Synopsis | Should -Be 'A script.'
        $data.ParameterSet.Parameter.Name | Should -Be 'Path'
    }
}

Describe 'Building a document' {
    BeforeEach { $doc = $help | New-HelpDoc }

    It 'starts empty' {
        $doc.Text | Should -BeNullOrEmpty
        $doc.HelpModuleData.Name | Should -Be 'Sample'
    }

    It 'adds text <Label>' -ForEach @(
        @{ Label = 'without a heading'; Heading = @{}; Expected = 'Hello' }
        @{ Label = 'as H1'; Heading = @{ H1 = $true }; Expected = '# Hello' }
        @{ Label = 'as H2'; Heading = @{ H2 = $true }; Expected = '## Hello' }
        @{ Label = 'as H3'; Heading = @{ H3 = $true }; Expected = '### Hello' }
    ) {
        Join-Markdown ($doc | Add-HelpDocText 'Hello' @Heading).Text | Should -Be "$Expected`n`n"
    }

    It 'adds a property of the module' {
        Join-Markdown ($doc | Add-ModuleProperty Name -H1 | Add-ModuleProperty Version).Text | Should -Be "# Sample`n`n1.2.3`n`n"
    }

    It 'adds a list of commands' {
        ($doc | Add-ModuleCommand).Text | Should -Match '- Get-Sample _Gets a sample\._'
    }

    It 'adds a list of links to commands' {
        $text = ($doc | Add-ModuleCommand -AsLinks).Text
        $text | Should -Match '- \[Get-Sample\]\(Get-Sample\.md\) _Gets a sample\._'
        $text | Should -Match '- \[Set-Sample\]\(Set-Sample\.md\) _No help description_'
    }

    It 'returns the text' {
        $doc | Add-HelpDocText 'Hello' | Out-HelpDoc | Should -Match '^Hello'
    }

    It 'writes a file, always with the extension md' {
        $doc | Add-HelpDocText 'Hello' | Out-HelpDoc -Path (Join-Path $TestDrive 'one.md')
        $doc | Out-HelpDoc -Path (Join-Path $TestDrive 'two.txt')
        Get-Content (Join-Path $TestDrive 'one.md') -TotalCount 1 | Should -Be 'Hello'
        Get-Content (Join-Path $TestDrive 'two.md') -TotalCount 1 | Should -Be 'Hello'
    }
}
