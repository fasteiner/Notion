function New-NotionCustomBlock
{
    <#
    .SYNOPSIS
        Creates a new Notion custom block from a custom block definition.

    .DESCRIPTION
        The New-NotionCustomBlock function creates an instance of a custom block that has been deployed to the
        workspace. The data sources of the definition can be overridden for this instance.

    .PARAMETER DefinitionId
        The id of the custom block definition the instance uses.

    .PARAMETER DataSource
        The data sources for this instance, objects or hashtables with key, data_source_id and property_ids_by_key.

    .EXAMPLE
        New-NotionCustomBlock -DefinitionId "11111111-1111-4111-8111-111111111111"

        Creates a custom block that uses the data sources of its definition.

    .OUTPUTS
        [notion_custom_block]

    .LINK
        https://developers.notion.com/reference/block#custom-block
    #>
    [CmdletBinding()]
    [OutputType([notion_custom_block])]
    param (
        [Parameter(Mandatory = $true, Position = 0, HelpMessage = "The id of the custom block definition")]
        [ValidateNotNullOrEmpty()]
        [string] $DefinitionId,

        [Parameter(HelpMessage = "Data sources with key, data_source_id and property_ids_by_key")]
        [object[]] $DataSource
    )

    process
    {
        return [notion_custom_block]::new($DefinitionId, $DataSource)
    }
}
