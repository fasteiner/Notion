function New-NotionBookmarkBlock
{
    <#
    .SYNOPSIS
        Creates a bookmark block.

    .DESCRIPTION
        Creates the object of a bookmark block. Add-NotionBlock or New-NotionPage sends it to Notion.
        Every parameter is optional, without parameters the block is empty.

    .PARAMETER Url
        The address the block shows.

    .PARAMETER Caption
        The caption: a string or rich text objects.

    .EXAMPLE
        New-NotionBookmarkBlock -Url "https://example.com" -Caption "Example"

        Creates a block with a caption.

    .OUTPUTS
        notion_bookmark_block

    .LINK
        https://developers.notion.com/reference/block#bookmark
    #>
    [CmdletBinding()]
    [OutputType([notion_bookmark_block])]
    param (
        [Parameter(Position = 0, ValueFromPipeline)]
        [string]$Url,

        [Parameter()]
        [object]$Caption
    )

    process
    {
        $block = [notion_bookmark_block]::new($Caption, $Url)
        $block.SetNotGivenParameters($PSBoundParameters)
        $block
    }
}
