function Invoke-NotionPageMarkdownUpdate
{
    <#
    .SYNOPSIS
        Sends one Markdown update of a page.

    .DESCRIPTION
        The common part of Add-, Update- and Set-NotionPageMarkdown: builds the body for the
        given operation, sends it and returns the page as Markdown after the update.
        What Notion changed or ignored is written as a warning.

    .PARAMETER PageId
        The id of the page.

    .PARAMETER Operation
        The operation of the endpoint: insert_content, update_content or replace_content.

    .PARAMETER Argument
        The fields of that operation.

    .OUTPUTS
        [notion_page_markdown], nothing if the call failed.

    .EXAMPLE
        Invoke-NotionPageMarkdownUpdate -PageId $id -Operation replace_content -Argument @{ new_str = "# Title" }

    .LINK
        https://developers.notion.com/reference/update-page-markdown
    #>
    [CmdletBinding()]
    [OutputType([notion_page_markdown])]
    param (
        [Parameter(Mandatory = $true)]
        [string] $PageId,

        [Parameter(Mandatory = $true)]
        [ValidateSet("insert_content", "update_content", "replace_content")]
        [string] $Operation,

        [Parameter(Mandatory = $true)]
        [hashtable] $Argument
    )

    $body = @{
        type             = $Operation
        $Operation       = $Argument
        # v1 is deprecated, and positions next to existing content need v2
        markdown_version = "v2"
    }
    $response = Invoke-NotionApiCall -uri "/pages/$PageId/markdown" -method PATCH -body $body
    if ($null -eq $response)
    {
        return
    }
    $result = [notion_page_markdown]::ConvertFromObject($response)
    foreach ($warning in $result.warnings)
    {
        $text = if ($warning -is [string]) { $warning } else { $warning.message ?? ($warning | ConvertTo-Json -Compress -Depth 5) }
        Write-Warning "Notion: $text"
    }
    return $result
}
