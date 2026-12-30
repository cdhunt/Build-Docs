<#
.SYNOPSIS
    Gets a sample.
.DESCRIPTION
    Gets a sample by its name.
.PARAMETER Name
    The name of the sample.
.PARAMETER All
    Gets every sample.
.NOTES
    A note about samples.
.LINK
    Set-Sample
.LINK
    https://example.com/samples
.OUTPUTS
    System.String
.EXAMPLE
    Get-Sample -Name One

    Gets the sample One.
.EXAMPLE
    Get-Sample -All

    Gets all of them.
#>
function Get-Sample {
    [CmdletBinding(DefaultParameterSetName = 'Name')]
    param (
        [Parameter(Mandatory, ValueFromPipeline, ParameterSetName = 'Name')]
        [string]
        $Name,

        [Parameter(ParameterSetName = 'All')]
        [switch]
        $All
    )
}

function Set-Sample {
    param ([int]$Value)
}
