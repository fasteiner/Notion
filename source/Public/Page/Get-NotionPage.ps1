function Get-NotionPage
{
    <#
    .SYNOPSIS
        Reads a Notion page with its properties.

    .DESCRIPTION
        The Get-NotionPage function reads a page: its properties, parent, icon and cover.
        Get-NotionPageChildren reads the content of the page.

    .PARAMETER PageId
        The ID of the page to read. IDs and pages can be piped in.

    .PARAMETER Raw
        Returns the answer of Notion as it is instead of a page object.

    .INPUTS
        [string], [notion_page]

    .OUTPUTS
        [notion_page]
        The page, or the answer of Notion with -Raw. Nothing if the request failed.

    .EXAMPLE
        Get-NotionPage -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787"

        Reads the page with this ID.

    .LINK
        https://developers.notion.com/reference/retrieve-a-page
    #>
    [CmdletBinding()]
    [OutputType([notion_page])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the page to read")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$PageId,

        [Parameter(HelpMessage = "Returns the answer of Notion as it is")]
        [switch]$Raw
    )

    process
    {
        $response = Invoke-NotionApiCall -method GET -uri "/pages/$PageId"
        if ($null -eq $response)
        {
            return
        }
        $Raw ? $response : [notion_page]::ConvertFromObject($response)
    }
}
