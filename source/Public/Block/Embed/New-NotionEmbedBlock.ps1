function New-NotionEmbedBlock
{
    <#
    .SYNOPSIS
        Creates an embed block.

    .DESCRIPTION
        Creates the object of an embed block. Add-NotionBlock or New-NotionPage sends it to Notion.
        Every parameter is optional, without parameters the block is empty.

    .PARAMETER Url
        The address the block shows.

    .PARAMETER Caption
        The caption: a string or rich text objects.

    .EXAMPLE
        New-NotionEmbedBlock -Url "https://example.com" -Caption "Example"

        Creates a block with a caption.

    .OUTPUTS
        notion_embed_block

    .LINK
        https://developers.notion.com/reference/block#embed
    #>
    [CmdletBinding()]
    [OutputType([notion_embed_block])]
    param (
        [Parameter(Position = 0, ValueFromPipeline)]
        [string]$Url,

        [Parameter()]
        [object]$Caption
    )

    process
    {
        $block = [notion_embed_block]::new($Url, $Caption)
        $block.SetNotGivenParameters($PSBoundParameters)
        $block
    }
}
