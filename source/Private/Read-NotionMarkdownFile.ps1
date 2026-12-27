function Read-NotionMarkdownFile
{
    <#
    .SYNOPSIS
        Reads a Markdown file for a page.

    .DESCRIPTION
        Returns the whole content of an existing file as one string, read as UTF-8.
        Throws a terminating error if the path is not a file or the file has no text, so nothing is
        sent to Notion.

    .PARAMETER Path
        The path of the file. It is taken literally, wildcard characters are not expanded.

    .OUTPUTS
        [string]

    .EXAMPLE
        Read-NotionMarkdownFile -Path ./notes.md
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [string] $Path
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf))
    {
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
                [System.IO.FileNotFoundException]::new("The file '$Path' does not exist."),
                "MarkdownFileNotFound",
                [System.Management.Automation.ErrorCategory]::ObjectNotFound,
                $Path
            ))
    }
    $content = [System.IO.File]::ReadAllText((Convert-Path -LiteralPath $Path))
    # Notion takes a text of only spaces and line breaks for an empty one, which would empty the page
    if ([string]::IsNullOrWhiteSpace($content))
    {
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
                [System.ArgumentException]::new("The file '$Path' is empty, no page was changed. To empty a page, use Set-NotionPageMarkdown -Clear."),
                "MarkdownFileEmpty",
                [System.Management.Automation.ErrorCategory]::InvalidData,
                $Path
            ))
    }
    return $content
}
