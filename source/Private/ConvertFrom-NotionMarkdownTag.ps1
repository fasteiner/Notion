function ConvertFrom-NotionMarkdownTag
{
    <#
    .SYNOPSIS
        Turns one block that Notion wrote as a tag into plain Markdown.

    .DESCRIPTION
        Gives each tag the nearest form plain Markdown has. The content of an unknown tag stays, only the tag is left out.

    .PARAMETER Name
        The name of the tag, for example callout.

    .PARAMETER Attribute
        The attributes of the tag.

    .PARAMETER Line
        The lines between the tags.

    .PARAMETER Marker
        What stands before a list item: "- " or its number.

    .PARAMETER Lost
        Collects what plain Markdown cannot hold.

    .OUTPUTS
        [string]

    .EXAMPLE
        ConvertFrom-NotionMarkdownTag -Name callout -Attribute @{ color = 'red' } -Line 'Text' -Marker '- ' -Lost $lost
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [string] $Name,

        [Parameter(Mandatory = $true)]
        [hashtable] $Attribute,

        [AllowEmptyCollection()]
        [AllowEmptyString()]
        [string[]] $Line = @(),

        [Parameter(Mandatory = $true)]
        [string] $Marker,

        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [System.Collections.Generic.HashSet[string]] $Lost
    )

    if ($Attribute['color'] -and $Attribute['color'] -ne 'default')
    {
        $null = $Lost.Add('colors')
    }
    $title = $Line.Count ? $Line[0] : ''
    $rest = @($Line | Select-Object -Skip 1)
    $level = $Name -eq 'toggle' ? $Attribute['heading'] : $Name
    if ($level -match '^h([1-6])$')
    {
        return ConvertFrom-NotionMarkdownBlock -Line (@("$('#' * $Matches[1]) $title", '') + $rest) -Lost $Lost
    }
    switch -Regex ($Name)
    {
        '^(todo|li|toggle)$'
        {
            $item = @{ Marker = $Name -eq 'li' ? $Marker : '- '; Line = @($title) + $rest; Lost = $Lost }
            if ($Name -eq 'todo') { $item.Task = $Attribute['checked'] -eq 'true' ? '[x] ' : '[ ] ' }
            return Format-NotionMarkdownItem @item
        }
        '^(ul|ol)$' { return ConvertFrom-NotionMarkdownBlock -Line $Line -Lost $Lost -Numbered:($Name -eq 'ol') }
        '^(quote|callout)$'
        {
            $text = ConvertFrom-NotionMarkdownBlock -Line $Line -Lost $Lost
            if ($Attribute['icon'] -match '^[^\x00-\x7F]')
            {
                # A heading, a list or code cannot have the icon in front
                $text = $Attribute['icon'] + ($text -match '^([-*+>#|`$]|\d+[.)] )' ? "`n`n" : ' ') + $text
            }
            return Format-NotionMarkdownQuote -Text $text.Trim()
        }
        '^table$' { return ConvertFrom-NotionMarkdownTable -Attribute $Attribute -Line $Line -Lost $Lost }
        '^equation$' { return "`$`$`n$($Line -join "`n")`n`$`$" }
        '^(page|database|folder|bookmark|embed|video|audio|pdf|file|image|external_object_instance)$'
        {
            $label = ConvertFrom-NotionMarkdownInline -Text ($Line -join ' ').Trim() -LineBreak ' ' -Lost $Lost
            $address = $Attribute['source'] ?? $Attribute['url']
            if ($Name -eq 'image') { return "![$label]($($address -match '[()\s]' ? "<$address>" : $address))" }
            return Format-NotionMarkdownLink -Label $label -Address $address
        }
        '^table-of-contents$' { $null = $Lost.Add('the table of contents'); return '' }
        '^unknown$' { $null = $Lost.Add("a block of the type '$($Attribute['alt'])'"); return '' }
        '^custom-block$' { $null = $Lost.Add('custom blocks'); return '' }
    }
    if ($Name -eq 'p' -and $title)
    {
        # Four spaces would make code of the text
        $Line = @($title.TrimStart()) + $rest
    }
    return ConvertFrom-NotionMarkdownBlock -Line $Line -Lost $Lost
}
