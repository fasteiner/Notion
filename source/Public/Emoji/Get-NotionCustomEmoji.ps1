function Get-NotionCustomEmoji
{
    <#
    .SYNOPSIS
        Lists the custom emojis of the workspace.

    .DESCRIPTION
        Returns the custom emojis of the workspace, or the one with a given name. The result can
        be used wherever a command takes an icon, for example for a page or a callout.

    .PARAMETER Name
        The exact name of a custom emoji. Nothing is returned if there is none with this name.

    .PARAMETER First
        Returns only the first custom emojis, at most this number.

    .EXAMPLE
        Get-NotionCustomEmoji | ForEach-Object { $_.custom_emoji.name }

        Lists the names of all custom emojis.

    .EXAMPLE
        Update-NotionPageProperty -PageId $pageId -icon (Get-NotionCustomEmoji -Name "bufo")

        Sets a custom emoji as the icon of a page.

    .OUTPUTS
        notion_custom_emoji

    .LINK
        https://developers.notion.com/reference/list-custom-emojis
    #>
    [CmdletBinding()]
    [OutputType([notion_custom_emoji])]
    param (
        [Parameter(Position = 0, ValueFromPipeline = $true, HelpMessage = "The exact name of the custom emoji")]
        [ValidateNotNullOrEmpty()]
        [string] $Name,

        [Parameter(HelpMessage = "The number of custom emojis to return at most")]
        [ValidateRange(1, [int]::MaxValue)]
        [int] $First
    )

    process
    {
        $call = @{ uri = "/custom_emojis"; method = "GET" }
        if ($Name)
        {
            $call.QueryParameter = @{ name = $Name }
        }
        if ($First)
        {
            $call.first = $First
        }
        foreach ($emoji in Invoke-NotionApiCall @call)
        {
            [notion_custom_emoji]::new($emoji.id, $emoji.name, $emoji.url)
        }
    }
}
