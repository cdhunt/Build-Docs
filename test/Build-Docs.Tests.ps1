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

    It 'returns the cmdlets of a compiled module' {
        Import-Module Microsoft.PowerShell.Host -Global
        $compiled = Get-HelpModuleData Microsoft.PowerShell.Host
        $compiled.Commands.Name | Sort-Object | Should -Be 'Start-Transcript', 'Stop-Transcript'
        Join-Markdown $compiled.ToMD() | Should -Match '\[Start-Transcript\]\(Start-Transcript\.md\)'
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

    It 'returns the notes and outputs' {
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

    It 'converts every section to Markdown' {
        $markdown = Join-Markdown $get.ToMD()
        [regex]::Matches($markdown, '(?m)^## (\w+)$') | ForEach-Object { $_.Groups[1].Value } |
            Should -Be 'Parameters', 'Examples', 'Links', 'Notes', 'Outputs'
        $markdown | Should -Match '(?m)^A note about samples\.$'
        $markdown | Should -Match '(?m)^- `System\.String`'
    }

    It 'links to commands of the module and to web pages' {
        $markdown = Join-Markdown $get.Link.ToMD()
        $markdown | Should -Be "- [Set-Sample](Set-Sample.md)`n- [https://example.com/samples](https://example.com/samples)"
    }

    It 'links to a page with a title' {
        # As in the XML help of a compiled module
        $source = [pscustomobject]@{
            Name         = 'Get-Titled'
            relatedLinks = [pscustomobject]@{ navigationLink = [pscustomobject]@{ linkText = 'Samples'; uri = 'https://example.com' } }
        }
        (Get-HelpCommandData -HelpSource $source).Link.ToMD() | Should -Be '- [Samples](https://example.com)'
    }

    It 'shows the syntax of each parameter set as Get-Help does' {
        $get.ParameterSet | ForEach-Object { $_.ToString() } | Should -Be '-Name <String>', '[-All]'
        $set.ParameterSet.ToString() | Should -Be '[[-Value] <int>]'
    }

    It 'has no template text in the help of its own commands' {
        (Get-HelpModuleData Build-Docs).Commands.Synopsis | Should -Not -Match 'e\.g\.'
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
        foreach ($data in (Get-HelpCommandData -HelpSource (Get-Help $script)), (Get-Help $script | Get-HelpCommandData -ErrorAction Stop)) {
            $data.Name | Should -Be 'script.ps1'
            $data.Synopsis | Should -Be 'A script.'
            $data.ParameterSet.Parameter.Name | Should -Be 'Path'
        }
    }

    It 'reads names from the pipeline' {
        ('Get-Sample', 'Set-Sample' | Get-HelpCommandData).Name | Should -Be 'Get-Sample', 'Set-Sample'
        (Get-Command Get-Sample | Get-HelpCommandData).Name | Should -Be 'Get-Sample'
        # The variable $_ of the caller is not pipeline input
        (Get-Help Set-Sample | ForEach-Object { Get-HelpCommandData -Name Get-Sample }).Name | Should -Be 'Get-Sample'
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

    It 'changes only the extension of the file' {
        $folder = (New-Item (Join-Path $TestDrive 'a.txt.d') -ItemType Directory).FullName
        $doc | Add-HelpDocText 'Hello' | Out-HelpDoc -Path (Join-Path $folder 'b.txt')
        $doc | Out-HelpDoc -Path (Join-Path $folder 'c')
        (Get-ChildItem $folder).Name | Sort-Object | Should -Be 'b.md', 'c.md'
    }

    It 'writes UTF-8 without a byte order mark' {
        $doc | Add-HelpDocText "caf$([char]0xe9)" | Out-HelpDoc -Path (Join-Path $TestDrive 'utf8.md')
        $bytes = [System.IO.File]::ReadAllBytes((Join-Path $TestDrive 'utf8.md'))
        $bytes[0..4] | Should -Be 0x63, 0x61, 0x66, 0xc3, 0xa9
    }

    It 'resolves a relative path against the current location' {
        Push-Location $TestDrive
        try { $doc | Add-HelpDocText 'Hello' | Out-HelpDoc -Path relative.md } finally { Pop-Location }
        Join-Path $TestDrive 'relative.md' | Should -Exist
    }

    It 'reports a directory that does not exist' {
        { $doc | Out-HelpDoc -Path (Join-Path $TestDrive 'none/file.md') -ErrorAction Stop } | Should -Throw
    }
}
