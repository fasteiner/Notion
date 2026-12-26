function New-NotionEquationBlock
{
    <#
    .SYNOPSIS
        Creates an equation block.

    .DESCRIPTION
        Creates the object of an equation block. Add-NotionBlock or New-NotionPage sends it to Notion.

    .PARAMETER Expression
        A KaTeX compatible string.

    .EXAMPLE
        New-NotionEquationBlock -Expression "e = mc^2"

        Creates a block with an equation.

    .OUTPUTS
        notion_equation_block

    .LINK
        https://developers.notion.com/reference/block#equation
    #>
    [CmdletBinding()]
    [OutputType([notion_equation_block])]
    param (
        [Parameter(Position = 0, ValueFromPipeline)]
        [string]$Expression
    )

    process
    {
        [notion_equation_block]::new($Expression)
    }
}
