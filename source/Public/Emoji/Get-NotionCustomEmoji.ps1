function Get-NotionCustomEmoji
{
    <#
    .SYNOPSIS
        Gets the custom emojis of the workspace.

    .DESCRIPTION
        Get-NotionCustomEmoji lists the emojis that were uploaded to the workspace through the
        `/v1/custom_emojis` endpoint. The result can be used wherever a Notion object takes an icon.

    .PARAMETER Name
        The exact name of the custom emoji. Returns all custom emojis if omitted.

    .EXAMPLE
        Get-NotionCustomEmoji

        Lists all custom emojis of the workspace.

    .EXAMPLE
        $icon = Get-NotionCustomEmoji -Name 'bufo'
        $parent = New-NotionParent -Type 'page_id' -Id 'd5f1d1a5-7b16-4c2a-a2a6-7d43574a1787'
        New-NotionPage -parent_obj $parent -Title 'My page' -Icon $icon

        Creates a page with the custom emoji "bufo" as its icon.

    .OUTPUTS
        notion_custom_emoji

    .LINK
        https://developers.notion.com/reference/list-custom-emojis
    #>
    [CmdletBinding()]
    [OutputType([notion_custom_emoji])]
    param (
        [Parameter(Position = 0, ValueFromPipeline = $true, HelpMessage = 'The exact name of the custom emoji.')]
        [ValidateNotNullOrEmpty()]
        [string]$Name
    )

    process
    {
        $uri = '/custom_emojis'
        if ($Name)
        {
            $uri += '?name={0}' -f [uri]::EscapeDataString($Name)
        }

        foreach ($emoji in (Invoke-NotionApiCall -Uri $uri -Method GET))
        {
            [notion_custom_emoji]::ConvertFromObject($emoji)
        }
    }
}
