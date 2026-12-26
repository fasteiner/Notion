function New-NotionStatusDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property for a status.

    .DESCRIPTION
        The New-NotionStatusDatabaseProperty function makes the definition of a property (column) of the type "status"
        with its options. Use it with New-NotionDatabase or Add-NotionDatabaseProperty. Nothing is sent to Notion.
        Without options, Notion uses "Not started", "In progress" and "Done".

    .PARAMETER Name
        The options: names, or objects with name, color and id. All of them, also from the pipeline, become the
        options of one property. The options of a property that was read can be given as they are.

    .PARAMETER Color
        The color of the options: default, gray, brown, orange, yellow, green, blue, purple, pink or red.
        An object with a color keeps its own. Without a color, Notion chooses.

    .PARAMETER Id
        The ID of an option that already exists in Notion. Only with a single name.

    .INPUTS
        [string], or objects with name, color and id

    .OUTPUTS
        [notion_status_database_property]

    .EXAMPLE
        New-NotionStatusDatabaseProperty -Name "Open", "Closed"

        Makes a property with two options.

    .EXAMPLE
        @{ name = "Low"; color = "green" }, @{ name = "High"; color = "red" } | New-NotionStatusDatabaseProperty

        Makes a property with two options in different colors.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([notion_status_database_property])]
    param (
        [Parameter(Position = 0, ValueFromPipeline = $true)]
        [object[]]$Name,

        [Parameter()]
        [ValidateSet('default', 'gray', 'brown', 'orange', 'yellow', 'green', 'blue', 'purple', 'pink', 'red')]
        [string]$Color,

        [Parameter()]
        [string]$Id
    )

    begin
    {
        $property = [notion_status_database_property]::new()
        $options = [System.Collections.Generic.List[object]]::new()
        $given = @{}
        foreach ($parameter in 'Color', 'Id')
        {
            if ($PSBoundParameters.ContainsKey($parameter))
            {
                $given[$parameter] = $PSBoundParameters[$parameter]
            }
        }
    }
    process
    {
        foreach ($item in $Name)
        {
            try
            {
                $options.Add([notion_status_option]::ConvertFromObject((ConvertTo-NotionOption -InputObject $item @given)))
            }
            catch
            {
                # Always ends the command: Notion removes the options that are missing in a list
                # Not ThrowTerminatingError: within if, $( ) or a function that would end only the innermost statement, and the
                # value would be $null, which removes or clears something in Notion. Without the preference, -ErrorAction
                # SilentlyContinue would ignore the throw.
                $ErrorActionPreference = 'Stop'
                throw [System.Management.Automation.ErrorRecord]::new(
                        [System.ArgumentException]::new($_.Exception.Message, $_.Exception),
                        "InvalidOption,$($MyInvocation.MyCommand.Name)", [System.Management.Automation.ErrorCategory]::InvalidArgument, $item)
            }
        }
    }
    end
    {
        if ($Id -and $options.Count -ne 1)
        {
            $ErrorActionPreference = 'Stop'
            throw [System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("-Id belongs to one option and needs exactly one name."),
                    "IdNeedsOneName,$($MyInvocation.MyCommand.Name)", [System.Management.Automation.ErrorCategory]::InvalidArgument, $Id)
        }
        if ($options.Count -gt 0)
        {
            $property.status.options = $options.ToArray()
        }
        $property
    }
}
