function Read-NotionMarkdownFile
{
    <#
    .SYNOPSIS
        Reads a Markdown file for a page.

    .DESCRIPTION
        Returns the whole content of an existing file as one string, read as UTF-8.
        Throws a terminating error if the path is not a file, so nothing is sent to Notion.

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
    # Get-Content -Raw returns nothing for an empty file, this returns an empty string
    return [System.IO.File]::ReadAllText((Convert-Path -LiteralPath $Path))
}
