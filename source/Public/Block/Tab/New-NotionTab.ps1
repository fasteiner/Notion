function New-NotionTab
{
    <#
    .SYNOPSIS
        Creates one tab for a Notion tab block.

    .DESCRIPTION
        The New-NotionTab function creates a single tab with a label, an optional icon and its content. In the API a
        tab is a paragraph block: its text is the label and its children are the content. Pass one or more tabs to
        New-NotionTabBlock.

    .PARAMETER Title
        The label of the tab, a string or rich text objects.

    .PARAMETER Icon
        The icon beside the label: an emoji, the URL of an image or a Notion icon object.

    .PARAMETER Children
        The blocks shown when the tab is selected.

    .EXAMPLE
        New-NotionTab -Title "Overview" -Icon "📋" -Children (New-NotionParagraphBlock -RichText "Content")

        Creates a tab with an icon and one paragraph as its content.

    .OUTPUTS
        [notion_paragraph_block]

    .LINK
        https://developers.notion.com/reference/block#tab
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Creates an object, changes nothing in Notion')]
    [CmdletBinding()]
    [OutputType([notion_paragraph_block])]
    param (
        [Parameter(Mandatory = $true, Position = 0, HelpMessage = "The label of the tab")]
        [ValidateNotNullOrEmpty()]
        [object] $Title,

        [Parameter(HelpMessage = "An emoji, the URL of an image or a Notion icon object")]
        [object] $Icon,

        [Parameter(HelpMessage = "The blocks shown when the tab is selected")]
        [notion_block[]] $Children
    )

    process
    {
        $tab = [notion_paragraph_block]::new($Title)
        $tab.paragraph.icon = [notion_icon]::Create($Icon)
        if ($Children)
        {
            $tab.paragraph.children = $Children
        }
        return $tab
    }
}
