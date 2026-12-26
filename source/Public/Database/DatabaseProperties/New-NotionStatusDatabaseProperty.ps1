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
        The names of the options. Names or objects with Name, Color and Id can be piped in, they become the
        options of one property.

    .PARAMETER Color
        The color of the options: default, gray, brown, orange, yellow, green, blue, purple, pink or red.

    .PARAMETER Id
        The ID of an option that already exists in Notion. Only with a single name.

    .INPUTS
        [string], or objects with the properties Name, Color and Id

    .OUTPUTS
        [notion_status_database_property]

    .EXAMPLE
        New-NotionStatusDatabaseProperty -Name "Open", "Closed"

        Makes a property with two options.

    .EXAMPLE
        [pscustomobject]@{ Name = "Low"; Color = "green" }, [pscustomobject]@{ Name = "High"; Color = "red" } | New-NotionStatusDatabaseProperty

        Makes a property with two options in different colors.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([notion_status_database_property])]
    param (
        [Parameter(Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [string[]]$Name,

        [Parameter(ValueFromPipelineByPropertyName = $true)]
        [notion_property_color]$Color = [notion_property_color]::default,

        [Parameter(ValueFromPipelineByPropertyName = $true)]
        [string]$Id
    )

    begin
    {
        $property = [notion_status_database_property]::new()
    }
    process
    {
        if ($Id -and @($Name).Count -ne 1)
        {
            $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("-Id belongs to one option and needs exactly one name."),
                    'IdNeedsOneName', [System.Management.Automation.ErrorCategory]::InvalidArgument, $Id))
        }
        # The color as a text: between two enums PowerShell converts by number, not by name
        $options = foreach ($item in $Name)
        {
            [notion_status]::ConvertFromObject(@{ name = $item; color = "$Color"; id = $Id ? $Id : $null })
        }
        if ($options)
        {
            $property.status.options += $options
        }
    }
    end
    {
        $property
    }
}
