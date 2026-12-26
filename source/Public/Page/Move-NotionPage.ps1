function Move-NotionPage
{
    <#
    .SYNOPSIS
        Moves a page to another parent.

    .DESCRIPTION
        Moves an existing page below another page or into the data source of a database. The page
        keeps its id and its content. The integration needs edit access to the page and to the
        new parent. Notion cannot move databases, and it does not accept the id of a database as
        the new parent: use the id of its data source.

    .PARAMETER PageId
        The id of the page to move. Accepts ids and pages from the pipeline.

    .PARAMETER ParentPageId
        The id of the page that becomes the new parent.

    .PARAMETER DataSourceId
        The id of the data source that becomes the new parent.

    .PARAMETER OmitMissingProperties
        Does not add properties of the page to the data source if they are missing there. Without
        it Notion adds supported properties that have a value.

    .EXAMPLE
        Move-NotionPage -PageId "195de922-1179-449f-ab80-75a27c979105" -ParentPageId "f336d0bc-b841-465b-8045-024475c079dd" -WhatIf

        Shows which page would be moved, without a change.

    .EXAMPLE
        Get-NotionPage -PageId $id | Move-NotionPage -DataSourceId $dataSourceId -OmitMissingProperties

        Moves a page into a database without new columns there.

    .OUTPUTS
        notion_page

    .LINK
        https://developers.notion.com/reference/move-page
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = "Medium", DefaultParameterSetName = "Page")]
    [OutputType([notion_page])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The id of the page to move")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string] $PageId,

        [Parameter(Mandatory = $true, Position = 1, ParameterSetName = "Page", HelpMessage = "The id of the new parent page")]
        [ValidateNotNullOrEmpty()]
        [string] $ParentPageId,

        [Parameter(Mandatory = $true, ParameterSetName = "DataSource", HelpMessage = "The id of the new parent data source")]
        [ValidateNotNullOrEmpty()]
        [string] $DataSourceId,

        [Parameter(ParameterSetName = "DataSource", HelpMessage = "Do not add missing properties to the data source")]
        [switch] $OmitMissingProperties
    )

    process
    {
        $type, $id = if ($DataSourceId) { "data_source_id", $DataSourceId } else { "page_id", $ParentPageId }
        if (-not $PSCmdlet.ShouldProcess($PageId, "Move page to $type $id"))
        {
            return
        }
        $body = @{ parent = @{ type = $type; $type = $id } }
        if ($OmitMissingProperties)
        {
            $body.missing_properties = "omit"
        }
        $response = Invoke-NotionApiCall -uri "/pages/$PageId/move" -method POST -body $body
        if ($null -eq $response)
        {
            return
        }
        return [notion_page]::ConvertFromObject($response)
    }
}
