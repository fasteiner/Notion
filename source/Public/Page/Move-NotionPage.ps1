function Move-NotionPage
{
    <#
    .SYNOPSIS
        Moves a page to another parent.

    .DESCRIPTION
        Moves an existing page below another page or into a database. The page keeps its id and its content. The
        integration needs edit access to the page and to the new parent. Notion cannot move databases.

    .PARAMETER PageId
        The id of the page to move. Accepts ids and pages from the pipeline.

    .PARAMETER ParentPageId
        The id of the page that becomes the new parent.

    .PARAMETER DatabaseId
        The id of the database to move the page into. It must have exactly one data source. If there are several, nothing
        is moved, and the error names them.

    .PARAMETER DataSourceId
        The id of the data source to move the page into, see Get-NotionDataSource.

    .EXAMPLE
        Move-NotionPage -PageId "195de922-1179-449f-ab80-75a27c979105" -ParentPageId "f336d0bc-b841-465b-8045-024475c079dd" -WhatIf

        Shows which page would be moved, without a change.

    .EXAMPLE
        Get-NotionPage -PageId $pageId | Move-NotionPage -ParentPageId "5c6a2821-6bb1-4a7e-b6e1-c50111515c3d"

        Moves a page from the pipeline.

    .EXAMPLE
        Move-NotionPage -PageId "195de922-1179-449f-ab80-75a27c979105" -DatabaseId "668d797c-76fa-4934-9b05-ad288df2d136" -WhatIf

        Shows into which data source of the database the page would be moved.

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

        [Parameter(Mandatory = $true, ParameterSetName = "Database", HelpMessage = "The id of the database to move the page into")]
        [ValidateNotNullOrEmpty()]
        [string] $DatabaseId,

        [Parameter(Mandatory = $true, ParameterSetName = "DataSource", HelpMessage = "The id of the data source to move the page into")]
        [ValidateNotNullOrEmpty()]
        [string] $DataSourceId
    )

    begin
    {
        $parent = switch ($PSCmdlet.ParameterSetName)
        {
            "Page" { @{ type = "page_id"; page_id = $ParentPageId } }
            "DataSource" { [notion_data_source_parent]::new($DataSourceId).ToRequest() }
            "Database"
            {
                $sourceId = Resolve-NotionDataSource -DatabaseId $DatabaseId -Cmdlet $PSCmdlet
                if ($sourceId)
                {
                    [notion_data_source_parent]::new($sourceId).ToRequest()
                }
            }
        }
        $target = $parent.type -eq "page_id" ? "page $ParentPageId" : "data source $($parent.data_source_id)"
    }
    process
    {
        # The error of the database is written already
        if (-not $parent -or -not $PSCmdlet.ShouldProcess($PageId, "Move page to $target"))
        {
            return
        }
        $version = $parent.data_source_id ? @{ APIVersion = $script:NotionDataSourceVersion } : @{}
        $response = Invoke-NotionApiCall -uri "/pages/$PageId/move" -method POST -body @{ parent = $parent } @version
        if ($null -eq $response)
        {
            return
        }
        return [notion_page]::ConvertFromObject($response)
    }
}
