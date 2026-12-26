function New-NotionHeadingBlock
{
    <#
    .SYNOPSIS
        Creates a heading block.

    .DESCRIPTION
        Creates the object of a heading block of the level 1, 2 or 3. Add-NotionBlock or New-NotionPage sends it to Notion.

    .PARAMETER RichText
        The text: one or more strings or rich text objects (see New-NotionRichText).
        Every object from the pipeline becomes a heading of its own.

    .PARAMETER Level
        The level of the heading, 1 is the largest.

    .PARAMETER Color
        The color of the text or its background.

    .PARAMETER Toggleable
        The heading can be opened and closed. Set automatically if there are children.

    .PARAMETER Children
        The blocks inside the heading.

    .EXAMPLE
        New-NotionHeadingBlock -RichText "Introduction" -Level 1

        Creates a large heading.

    .EXAMPLE
        New-NotionHeadingBlock -RichText "Details" -Level 2 -Children (New-NotionParagraphBlock -RichText "Hidden at first")

        Creates a heading that can be opened, with a paragraph inside.

    .OUTPUTS
        notion_heading_block

    .LINK
        https://developers.notion.com/reference/block#headings
    #>
    [CmdletBinding()]
    [Alias('New-NotionHeading')]
    [OutputType([notion_heading_block])]
    param (
        [Parameter(Mandatory, Position = 0, ValueFromPipeline)]
        [AllowEmptyCollection()]
        [AllowEmptyString()]
        [Alias('Text')]
        [object[]]$RichText,

        [Parameter(Mandatory, Position = 1)]
        [ValidateRange(1, 4)]
        [int]$Level,

        [Parameter()]
        [notion_color]$Color = [notion_color]::default,

        [Parameter()]
        [Alias('is_toggleable')]
        [switch]$Toggleable,

        [Parameter()]
        [notion_block[]]$Children
    )

    process
    {
        # The API accepts children only in a toggleable heading
        $block = [notion_heading_block]::Create($Level, $RichText, $Color, ($Toggleable -or $Children.Count -gt 0))
        if ($Children)
        {
            $block.addChildren($Children)
        }
        $block.SetNotGivenParameters($PSBoundParameters)
        $block
    }
}
