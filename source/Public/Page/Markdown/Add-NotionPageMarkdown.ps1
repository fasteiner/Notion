function Add-NotionPageMarkdown
{
    <#
    .SYNOPSIS
        Inserts Markdown into a page.

    .DESCRIPTION
        Inserts Notion-flavored Markdown at the start or the end of a page, or next to existing
        content. The content that is already there does not change.

    .PARAMETER PageId
        The id of the page. Accepts ids and pages from the pipeline.

    .PARAMETER Markdown
        The Markdown to insert, not empty.

    .PARAMETER Path
        A Markdown file (UTF-8) to insert, not empty. The path is taken literally.

    .PARAMETER Plain
        The Markdown is plain Markdown, as other programs write it, and not Notion's own. Places that Notion would read
        differently are changed before, for example "100 $ and 200 $". See ConvertTo-NotionMarkdown.
        The Anchor is not converted: it is always the Markdown of Notion.

    .PARAMETER Position
        Where to insert: End (default), Start, or After or Before the content given with Anchor.

    .PARAMETER Anchor
        Existing content of the page for the positions After and Before, copied exactly from
        Get-NotionPageMarkdown. It starts where a block starts, including its Markdown syntax
        ("## Next steps"), and matches exactly one place.

    .EXAMPLE
        Add-NotionPageMarkdown -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787" -Markdown "## Notes`n- first"

        Appends a heading and a list item to the page.

    .EXAMPLE
        Add-NotionPageMarkdown -PageId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787" -Path ./notes.md -Position After -Anchor "## Notes"

        Inserts the content of a file after a heading.

    .OUTPUTS
        notion_page_markdown

    .LINK
        https://developers.notion.com/reference/update-page-markdown
    #>
    [CmdletBinding(SupportsShouldProcess = $true, DefaultParameterSetName = "Markdown")]
    [OutputType([notion_page_markdown])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The id of the page")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string] $PageId,

        [Parameter(Mandatory = $true, Position = 1, ParameterSetName = "Markdown", HelpMessage = "The Markdown to insert")]
        [ValidateNotNullOrEmpty()]
        [string] $Markdown,

        [Parameter(Mandatory = $true, ParameterSetName = "Path", HelpMessage = "The Markdown file to insert")]
        [ValidateNotNullOrEmpty()]
        [string] $Path,

        [Parameter(HelpMessage = "The Markdown is plain, not Notion's own")]
        [switch] $Plain,

        [Parameter(HelpMessage = "Where to insert the Markdown")]
        [ValidateSet("Start", "End", "After", "Before")]
        [string] $Position = "End",

        [Parameter(HelpMessage = "Existing content for the positions After and Before")]
        [string] $Anchor
    )

    begin
    {
        $anchored = $Position -in "After", "Before"
        if ($anchored -ne [bool] $Anchor)
        {
            $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("Anchor belongs to the positions After and Before, and they need it."),
                    "AnchorDoesNotFitPosition",
                    [System.Management.Automation.ErrorCategory]::InvalidArgument,
                    $Position
                ))
        }
        try
        {
            $content = if ($Path) { Read-NotionMarkdownFile -Path $Path } else { $Markdown }
            if ($Plain)
            {
                $content = ConvertTo-NotionMarkdown -Markdown $content
            }
        }
        catch
        {
            # Has to end the command, else it would go on without a text, or with one that was not converted
            $PSCmdlet.ThrowTerminatingError($_)
        }
        if ($Plain -and [string]::IsNullOrWhiteSpace($content))
        {
            $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("The Markdown has no text, only spaces, line breaks, comments or definitions of links. Nothing was added."),
                    'MarkdownEmpty', [System.Management.Automation.ErrorCategory]::InvalidArgument, $Position))
        }
        $target = if ($anchored)
        {
            @{ type = "$($Position.ToLowerInvariant())_content"; anchor = $Anchor -replace "`r`n", "`n" }
        }
        else
        {
            @{ type = $Position.ToLowerInvariant() }
        }
    }

    process
    {
        if ($PSCmdlet.ShouldProcess($PageId, "Insert Markdown ($Position)"))
        {
            Invoke-NotionPageMarkdownUpdate -PageId $PageId -Operation insert_content -Argument @{
                content  = $content -replace "`r`n", "`n"
                position = $target
            }
        }
    }
}
