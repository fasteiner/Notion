function New-NotionColumnListBlock
{
    <#
    .SYNOPSIS
        Creates a column list block.

    .DESCRIPTION
        Creates the object of a column list block. Add-NotionBlock or New-NotionPage sends it to Notion.

    .PARAMETER Children
        The columns (see New-NotionColumnBlock). The API needs at least two.
        All blocks from the pipeline belong to the same column list.

    .EXAMPLE
        $left = New-NotionParagraphBlock -RichText "left" | New-NotionColumnBlock
        $right = New-NotionParagraphBlock -RichText "right" | New-NotionColumnBlock
        New-NotionColumnListBlock -Children $left, $right

        Creates two columns side by side.

    .OUTPUTS
        notion_column_list_block

    .LINK
        https://developers.notion.com/reference/block#column-list-and-column
    #>
    [CmdletBinding()]
    [OutputType([notion_column_list_block])]
    param (
        [Parameter(Position = 0, ValueFromPipeline)]
        [notion_block[]]$Children
    )

    begin
    {
        $block = [notion_column_list_block]::new()
    }

    process
    {
        foreach ($child in $Children)
        {
            $block.add($child)
        }
    }

    end
    {
        $block
    }
}
