function New-NotionIcon
{
    <#
    .SYNOPSIS
        Creates an icon from the icon set of Notion.

    .DESCRIPTION
        New-NotionIcon creates one of the icons that Notion shows on the "Icons" tab of its icon picker.
        The result can be used as the icon of a page. Use New-NotionEmoji for a standard emoji
        and Get-NotionCustomEmoji for an emoji of the workspace.

        Notion checks the name when the icon is used.

    .PARAMETER Name
        The name of the icon as the icon picker shows it, for example "pizza" or "star circle".

    .PARAMETER Color
        The color of the icon. The default is gray.

    .EXAMPLE
        New-NotionIcon -Name 'pizza' -Color blue

        Creates a blue pizza icon.

    .EXAMPLE
        $parent = New-NotionParent -Type 'page_id' -Id 'd5f1d1a5-7b16-4c2a-a2a6-7d43574a1787'
        New-NotionPage -parent_obj $parent -Title 'My page' -Icon (New-NotionIcon 'star circle')

        Creates a page with a gray star icon.

    .OUTPUTS
        notion_native_icon

    .LINK
        https://developers.notion.com/reference/emoji-and-icon#icon
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only creates an object in memory.')]
    [CmdletBinding()]
    [OutputType([notion_native_icon])]
    param (
        [Parameter(Mandatory = $true, Position = 0, HelpMessage = 'The name of the icon as the icon picker shows it.')]
        [ValidateNotNullOrEmpty()]
        [string]$Name,

        [Parameter(Position = 1, HelpMessage = 'The color of the icon.')]
        [notion_icon_color]$Color = [notion_icon_color]::gray
    )

    return [notion_native_icon]::new($Name, $Color)
}
