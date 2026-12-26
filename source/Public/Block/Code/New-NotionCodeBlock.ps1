function New-NotionCodeBlock
{
    <#
    .SYNOPSIS
        Creates a code block.

    .DESCRIPTION
        Creates the object of a code block. Add-NotionBlock or New-NotionPage sends it to Notion.
        Every parameter is optional, without parameters the block is empty.

    .PARAMETER RichText
        The code: one or more strings or rich text objects (see New-NotionRichText).

    .PARAMETER Caption
        The caption: a string or rich text objects.

    .PARAMETER Language
        The programming language, for example powershell, json or c#. Defaults to "plain text".

    .EXAMPLE
        New-NotionCodeBlock -RichText '$a = 1' -Language powershell

        Creates a block with PowerShell code.

    .EXAMPLE
        Get-Process | Out-String | New-NotionCodeBlock -Caption "Processes"

        Creates a block with the output of a command.

    .OUTPUTS
        notion_code_block

    .LINK
        https://developers.notion.com/reference/block#code
    #>
    [CmdletBinding()]
    [OutputType([notion_code_block])]
    param (
        [Parameter(Position = 0, ValueFromPipeline)]
        [Alias('Text', 'Code', 'Content')]
        [object[]]$RichText,

        [Parameter()]
        [object]$Caption,

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$Language = 'plain text'
    )

    process
    {
        $block = [notion_code_block]::new($RichText, $Caption, $Language)
        $block.SetNotGivenParameters($PSBoundParameters)
        $block
    }
}
