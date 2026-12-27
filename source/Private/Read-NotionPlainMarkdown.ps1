function Read-NotionPlainMarkdown
{
    <#
    .SYNOPSIS
        Reads plain Markdown into its blocks.

    .DESCRIPTION
        Uses Markdig, the parser that comes with PowerShell 7 for ConvertFrom-Markdown, with the position of every part.

    .PARAMETER Text
        The plain Markdown of a whole document.

    .OUTPUTS
        Markdig.Syntax.MarkdownDocument

    .EXAMPLE
        Read-NotionPlainMarkdown -Text '# Title'
    #>
    [CmdletBinding()]
    [OutputType([System.Object[]])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string] $Text
    )

    if (-not ('Markdig.Markdown' -as [type]))
    {
        # The first call loads the parser
        $null = Microsoft.PowerShell.Utility\ConvertFrom-Markdown -InputObject 'x'
    }
    $markdig = 'Markdig.Markdown' -as [type]
    if (-not $markdig)
    {
        throw [System.InvalidOperationException]::new("This PowerShell has no parser for Markdown (Markdig), which plain Markdown needs. Use the commands without -Plain.")
    }
    $extension = 'Markdig.MarkdownExtensions' -as [type]
    $builder = New-Object -TypeName 'Markdig.MarkdownPipelineBuilder'
    $builder.PreciseSourceLocation = $true
    $null = $extension::UsePipeTables($builder)
    $null = $extension::UseTaskLists($builder)
    $null = $extension::UseMathematics($builder)
    # The comma keeps the document together, it is a list of blocks
    return , $markdig::Parse($Text, $builder.Build())
}
