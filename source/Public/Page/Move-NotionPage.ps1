function Move-NotionPage
{
    <#
    .SYNOPSIS
        Moves a page to another parent.

    .DESCRIPTION
        Moves an existing page below another page. The page keeps its id and its content. The
        integration needs edit access to the page and to the new parent. Notion cannot move
        databases, and it does not accept the id of a database as the new parent.

    .PARAMETER PageId
        The id of the page to move. Accepts ids and pages from the pipeline.

    .PARAMETER ParentPageId
        The id of the page that becomes the new parent.

    .EXAMPLE
        Move-NotionPage -PageId "195de922-1179-449f-ab80-75a27c979105" -ParentPageId "f336d0bc-b841-465b-8045-024475c079dd" -WhatIf

        Shows which page would be moved, without a change.

    .EXAMPLE
        Get-NotionPage -PageId $pageId | Move-NotionPage -ParentPageId "5c6a2821-6bb1-4a7e-b6e1-c50111515c3d"

        Moves a page from the pipeline.

    .OUTPUTS
        notion_page

    .LINK
        https://developers.notion.com/reference/move-page
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = "Medium")]
    [OutputType([notion_page])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The id of the page to move")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string] $PageId,

        [Parameter(Mandatory = $true, Position = 1, HelpMessage = "The id of the new parent page")]
        [ValidateNotNullOrEmpty()]
        [string] $ParentPageId
    )

    process
    {
        if (-not $PSCmdlet.ShouldProcess($PageId, "Move page to page $ParentPageId"))
        {
            return
        }
        $body = @{ parent = @{ type = "page_id"; page_id = $ParentPageId } }
        $response = Invoke-NotionApiCall -uri "/pages/$PageId/move" -method POST -body $body
        if ($null -eq $response)
        {
            return
        }
        return [notion_page]::ConvertFromObject($response)
    }
}
