function ConvertTo-NotionPageMarkdown
{
    <#
    .SYNOPSIS
        Converts an answer with the Markdown of a page.

    .DESCRIPTION
        Returns the class for the answer of Notion. Writes a warning for everything Notion changed
        or ignored, and one if the Markdown is not the whole page.

    .PARAMETER Response
        The answer of Invoke-NotionApiCall. Nothing is returned if the call failed.

    .OUTPUTS
        [notion_page_markdown]

    .EXAMPLE
        ConvertTo-NotionPageMarkdown -Response $response
    #>
    [CmdletBinding()]
    [OutputType([notion_page_markdown])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowNull()]
        [object] $Response
    )

    if ($null -eq $Response)
    {
        return
    }
    $result = [notion_page_markdown]::ConvertFromObject($Response)
    foreach ($warning in $result.warnings)
    {
        $text = if ($warning -is [string]) { $warning } else { $warning.message ?? ($warning | ConvertTo-Json -Compress -Depth 5) }
        Write-Warning "Notion: $text"
    }
    if ($result.truncated -or $result.unknown_block_ids -or $result.markdown -match "<unknown\b")
    {
        Write-Warning "The Markdown of '$($result.id)' is not the whole page. Blocks that are missing are marked with <unknown> or listed in unknown_block_ids."
    }
    return $result
}
