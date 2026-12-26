function New-NotionMultiSelectDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property for any of several options.

    .DESCRIPTION
        The New-NotionMultiSelectDatabaseProperty function makes the definition of a property (column) of the type "multi_select"
        with its options. Use it with New-NotionDatabase or Add-NotionDatabaseProperty. Nothing is sent to Notion.

    .PARAMETER Name
        The options: names, or objects with name, color, description and id. All of them, also from the pipeline, become the
        options of one property. The options of a property that was read can be given as they are.

    .PARAMETER Color
        The color of the options: default, gray, brown, orange, yellow, green, blue, purple, pink or red.
        An object with a color keeps its own. Without a color, Notion chooses.

    .PARAMETER Id
        The ID of an option that already exists in Notion. Only with a single name.

    .PARAMETER Description
        The description of the options. An object with a description keeps its own.
        An empty text removes the description of an option that already exists, $null changes nothing.

    .INPUTS
        [string], or objects with name, color, description and id

    .OUTPUTS
        [notion_multi_select_database_property]

    .EXAMPLE
        New-NotionMultiSelectDatabaseProperty -Name "Open", "Closed"

        Makes a property with two options.

    .EXAMPLE
        @{ name = "Low"; color = "green" }, @{ name = "High"; color = "red" } | New-NotionMultiSelectDatabaseProperty

        Makes a property with two options in different colors.

    .EXAMPLE
        New-NotionMultiSelectDatabaseProperty -Name "Low" -Color green -Description "Can wait"

        Makes a property with an option that has a description.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Passed on with PSBoundParameters.')]
    [CmdletBinding()]
    [OutputType([notion_multi_select_database_property])]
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
        [object]$Description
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
        $property = [notion_multi_select_database_property]::new()
        # An error has to end everything around this command, too. Else @{ Total = if (...) { ... } } would go on with $null,
        # which removes the property.
        $ErrorActionPreference = 'Stop'
        Add-NotionPropertyOption -Property $property -Option $options -Parameter $PSBoundParameters -Cmdlet $PSCmdlet
        $property
    }
}
