function Get-NotionMarkdownFenceEdit
{
    <#
    .SYNOPSIS
        Finds the change for the language of a code block.

    .DESCRIPTION
        Notion takes a code block without a language, or with one it does not know, for JavaScript. Such a block becomes plain
        text. Notion knows the names of the module and the short forms in the list below.

    .PARAMETER Block
        The code block, as Markdig read it.

    .PARAMETER Source
        The text of the whole document.

    .OUTPUTS
        [pscustomobject]

    .EXAMPLE
        Get-NotionMarkdownFenceEdit -Block $block -Source $text
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param (
        [Parameter(Mandatory = $true)]
        [object] $Block,

        [Parameter(Mandatory = $true)]
        [string] $Source
    )

    $short = @{
        ps1 = 'powershell'; pwsh = 'powershell'; ps = 'powershell'; py = 'python'; js = 'javascript'; jsx = 'javascript'; node = 'javascript'
        ts = 'typescript'; tsx = 'typescript'; sh = 'bash'; zsh = 'bash'; console = 'shell'; 'shell-session' = 'shell'; yml = 'yaml'
        cs = 'c#'; csharp = 'c#'; cpp = 'c++'; fs = 'f#'; fsharp = 'f#'; vb = 'visual basic'; rb = 'ruby'; rs = 'rust'; kt = 'kotlin'
        md = 'markdown'; tex = 'latex'; jsonc = 'json'; json5 = 'json'; dockerfile = 'docker'; golang = 'go'; objc = 'objective-c'
        make = 'makefile'; htm = 'html'; xhtml = 'html'; text = 'txt'; plaintext = 'txt'; txt = 'txt'
    }
    $start = $Block.Span.Start
    $end = $Source.IndexOf("`n", $start)
    $line = $Source.Substring($start, ($end -lt 0 ? $Source.Length : $end) - $start)
    $fence = $line -replace '^([`~]+).*$', '$1'
    $name = "$($Block.Info)" -replace '^\{?\.?|\}$'
    $language = $short[$name] ?? ($name -and [code_structure]::IsValidLanguage($name) ? $name.ToLowerInvariant() : 'txt')
    if ("$fence$language" -cne $line)
    {
        [pscustomobject]@{ Start = $start; Length = $line.Length; Text = "$fence$language" }
    }
}
