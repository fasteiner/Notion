function ConvertFrom-NotionMarkdownTable
{
    <#
    .SYNOPSIS
        Turns a table that Notion wrote as tags into a table of plain Markdown.

    .DESCRIPTION
        A table in plain Markdown always has a header. It is empty when the table in Notion has none.

    .PARAMETER Attribute
        The attributes of the table.

    .PARAMETER Line
        The lines between the tags of the table.

    .PARAMETER Lost
        Collects what plain Markdown cannot hold.

    .OUTPUTS
        [string]

    .EXAMPLE
        ConvertFrom-NotionMarkdownTable -Attribute @{ 'header-row' = 'true' } -Line $lines -Lost $lost
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable] $Attribute,

        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string[]] $Line,

        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [System.Collections.Generic.HashSet[string]] $Lost
    )

    $text = $Line -join "`n"
    if ($text -match '<(tr|td|th|col)\s[^>]*color="(?!default")')
    {
        $null = $Lost.Add('colors')
    }
    if ($Attribute['header-column'] -eq 'true')
    {
        $null = $Lost.Add('the header column of a table')
    }
    $rows = [System.Collections.Generic.List[object]]::new()
    foreach ($row in [regex]::Matches($text, '(?s)<tr(?:\s[^>]*)?>(.*?)</tr>'))
    {
        $cells = foreach ($cell in [regex]::Matches($row.Groups[1].Value, '(?s)<(t[dh])(?:\s[^>]*)?(?:/>|>(.*?)</\1>)'))
        {
            (ConvertFrom-NotionMarkdownInline -Text $cell.Groups[2].Value.Trim() -LineBreak '<br>' -Lost $Lost) -replace '\n', ' ' -replace '(?<!\\)\|', '\|'
        }
        $rows.Add(@($cells))
    }
    if (-not $rows.Count)
    {
        return ''
    }
    $width = ($rows | ForEach-Object { $_.Count } | Measure-Object -Maximum).Maximum
    if ($Attribute['header-row'] -ne 'true')
    {
        $rows.Insert(0, @(@('') * $width))
    }
    $lines = @($rows | ForEach-Object { "| $((@($_) + @('') * ($width - $_.Count)) -join ' | ') |" })
    return (@($lines[0], "|$(' --- |' * $width)") + ($lines | Select-Object -Skip 1)) -join "`n"
}
