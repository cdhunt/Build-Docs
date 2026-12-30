<#
.SYNOPSIS
    Returns an object representation of the help of a command or script.
.DESCRIPTION
    Returns an object representation of the help of a function, cmdlet or script. Its ToMD method converts the help to Markdown.
.PARAMETER Name
    The name of a function or cmdlet.
.PARAMETER HelpSource
    The output of Get-Help, for example for a script file.
.LINK
    Get-HelpModuleData
.EXAMPLE
    (Get-HelpCommandData Out-HelpDoc).ToMD()

    Converts the help of a command to Markdown.
.EXAMPLE
    Get-Help ./build.ps1 | Get-HelpCommandData

    Reads the help of a script.
#>
function Get-HelpCommandData {
    [CmdletBinding(DefaultParameterSetName = 'byName')]
    param (
        [Parameter(Mandatory,
            Position = 0,
            ValueFromPipeline,
            ValueFromPipelineByPropertyName, ParameterSetName = 'byName')]
        [String]
        $Name,

        [Parameter(Mandatory,
            Position = 0,
            ValueFromPipeline,
            ParameterSetName = 'byObject')]
        [PSCustomObject]
        $HelpSource
    )

    begin {
        $commandToMd = [scriptblock] {
            param([string]$heading = '#')

            '{0} {1}{2}' -f $heading, $this.Name, [System.Environment]::NewLine

            if ($null -ne $this.Description) {
                $this.Description

                '{1}{0}# Parameters' -f $heading, [System.Environment]::NewLine
            }

            if ($null -ne $this.ParameterSet) {
                $this.ParameterSet.ToMD()

                if ($this.Example) {
                    '{1}{0}# Examples{1}' -f $heading, [System.Environment]::NewLine

                    $this.Example.ToMD()
                }
            }

            if ($this.Link) {
                '{1}{0}# Links{1}' -f $heading, [System.Environment]::NewLine

                $this.Link.ToMD()
            }

            if ($this.Note) {
                '{1}{0}# Notes{1}' -f $heading, [System.Environment]::NewLine

                $this.Note.ToMD()
            }

            if ($this.Output) {
                '{1}{0}# Outputs{1}' -f $heading, [System.Environment]::NewLine

                $this.Output.ToMD()
            }
        }
    }

    process {

        # The output of Get-Help has a property Name, so from the pipeline it binds to the parameter Name
        $data = if ($PSBoundParameters.ContainsKey('HelpSource')) {
            $HelpSource
        } elseif ($MyInvocation.ExpectingInput -and $_.PSTypeNames -match 'HelpInfo') {
            $_
        } else {
            Get-Help -Name $Name -Category Function, Cmdlet
        }

        # The name of a script is its full path
        $commandName = if ($data.Category -eq 'ExternalScript') { Split-Path $data.Name -Leaf } elseif ($data.Name) { $data.Name } else { $Name }

        $commandData = [PSCustomObject]@{
            PSTypeName   = 'HelpCommandData'
            Name         = $commandName
            Synopsis     = $data.Synopsis
            Description  = Get-Description $data $data.Synopsis
            ParameterSet = Get-ParameterSet $data
            Example      = Get-Example $data
            Note         = Get-Note $data
            Link         = Get-Link $data
            Output       = Get-Output $data
        }

        $commandData | Add-Member -MemberType ScriptMethod -Name ToMD -Value $commandToMd
        $commandData | Write-Output
    }

    end {

    }
}