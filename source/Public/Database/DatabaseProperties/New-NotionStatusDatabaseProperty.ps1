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
        The options: names, or objects with name, color, description, group and id. All of them, also from the pipeline, become the
        options of one property. The options of a property that was read can be given as they are.

    .PARAMETER Color
        The color of the options: default, gray, brown, orange, yellow, green, blue, purple, pink or red.
        An object with a color keeps its own. Without a color, Notion chooses.

    .PARAMETER Id
        The ID of an option that already exists in Notion. Only with a single name.

    .PARAMETER Description
        The description of the options. An object with a description keeps its own.
        An empty text removes the description of an option that already exists, $null changes nothing.

    .PARAMETER Group
        The group of the options: To-do, In progress or Complete. An object with a group keeps its own.
        Without a group, Notion puts new options into To-do. Groups can be renamed in Notion, but the API knows
        only these names.

    .INPUTS
        [string], or objects with name, color, description, group and id

    .OUTPUTS
        [notion_status_database_property]

    .EXAMPLE
        New-NotionStatusDatabaseProperty -Name "Open", "Closed"

        Makes a property with two options.

    .EXAMPLE
        @{ name = "Low"; color = "green" }, @{ name = "High"; color = "red" } | New-NotionStatusDatabaseProperty

        Makes a property with two options in different colors.

    .EXAMPLE
        New-NotionStatusDatabaseProperty -Name "Shipped" -Color green -Group "Complete" -Description "The customer has it"

        Makes a property with an option in the group "Complete".

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Passed on with PSBoundParameters.')]
    [CmdletBinding()]
    [OutputType([notion_status_database_property])]
    param (
        [Parameter(Position = 0, ValueFromPipeline = $true)]
        [object[]]$Name,

        [Parameter()]
        [ValidateSet('default', 'gray', 'brown', 'orange', 'yellow', 'green', 'blue', 'purple', 'pink', 'red')]
        [string]$Color,

        [Parameter()]
        [string]$Id,

        [Parameter()]
        [AllowNull()]
        [object]$Description,

        [Parameter()]
        [ValidateSet('To-do', 'In progress', 'Complete')]
        [string]$Group
    )

    begin
    {
        $options = [System.Collections.Generic.List[object]]::new()
    }
    process
    {
        foreach ($item in $Name)
        {
            $options.Add($item)
        }
    }
    end
    {
        $property = [notion_status_database_property]::new()
        # An error has to end everything around this command, too. Else @{ Total = if (...) { ... } } would go on with $null,
        # which removes the property.
        $ErrorActionPreference = 'Stop'
        Add-NotionPropertyOption -Property $property -Option $options -Parameter $PSBoundParameters -Cmdlet $PSCmdlet
        $property
    }
}
