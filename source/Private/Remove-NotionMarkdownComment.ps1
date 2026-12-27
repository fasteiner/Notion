function Remove-NotionMarkdownComment
{
    <#
    .SYNOPSIS
        Removes the comments from plain Markdown.

    .DESCRIPTION
        Only the comments themselves: a text in the same line stays. In code they stay too.

    .PARAMETER Text
        The plain Markdown of a whole document.

    .OUTPUTS
        [string]

    .EXAMPLE
        Remove-NotionMarkdownComment -Text 'a <!-- b --> c'
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string] $Text
    )

    do
    {
        $before = $Text
        $comments = [regex]::Matches($Text, '(?m)(?<=^[ \t>]*(?:(?:[-+*]|\d{1,9}[.)])[ \t]+)*)<!--(?s:.*?)-->[ \t]*|<!--(?s:.*?)-->')
        if (-not $comments.Count)
        {
            return $Text
        }
        $html = @(Get-NotionMarkdownSpan -Text $Text -Type 'HtmlBlock', 'HtmlInline')
        foreach ($comment in $comments | Sort-Object -Property Index -Descending)
        {
            $end = $comment.Index + $comment.Value.TrimEnd().Length - 1
            if ($html.Where({ $_.Start -le $comment.Index -and $_.End -ge $end }))
            {
                $Text = $Text.Remove($comment.Index, $comment.Length)
            }
        }
        # What stood behind a comment is read anew, it may have comments of its own
    } while ($Text -cne $before)
    return $Text
}
