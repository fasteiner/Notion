function Get-NotionPageChildren
{
    <#
    .SYNOPSIS
        Reads the content of a Notion page.

    .DESCRIPTION
        The Get-NotionPageChildren function returns the blocks of a page. It calls Get-NotionBlockChildren:
        for Notion, a page is a block as well. With -Recurse or -MaxDepth it also reads what is inside these blocks.

    .PARAMETER PageId
        The ID of the page whose blocks are read. IDs and pages can be piped in.

    .PARAMETER Recurse
        Reads the blocks inside the blocks as well, all levels. They are in the property "children" of their block.
        The content of child pages is not read. Every block with children costs one request.

    .PARAMETER MaxDepth
        The number of levels to read. 1 (default) reads only the blocks of the first level, 2 also the blocks inside
        them. It cannot be used together with -Recurse.

    .INPUTS
        [string], [notion_page]

    .OUTPUTS
        [notion_block]
        The blocks of the page.

    .EXAMPLE
        Get-NotionPageChildren -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787"

        Reads the blocks of the page.

    .EXAMPLE
        Get-NotionPage -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787" | Get-NotionPageChildren

        Reads the blocks of the piped page.

    .EXAMPLE
        Get-NotionPageChildren -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787" -Recurse

        Reads the whole content of the page, also what is inside toggles, lists, columns and tables.

    .LINK
        https://developers.notion.com/reference/get-block-children
    #>
    [CmdletBinding()]
    [OutputType([notion_block])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the page to get the children from")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$PageId,

        [Parameter(HelpMessage = "Read the blocks inside the blocks as well")]
        [switch]$Recurse,

        [Parameter(HelpMessage = "The number of levels to read")]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$MaxDepth = 1
    )

    process
    {
        $depth = @{}
        foreach ($name in 'Recurse', 'MaxDepth')
        {
            if ($PSBoundParameters.ContainsKey($name))
            {
                $depth[$name] = $PSBoundParameters[$name]
            }
        }
        Get-NotionBlockChildren -BlockId $PageId @depth
    }
}
