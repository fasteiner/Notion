function Add-ReleaseNotesLink
{
    <#
    .SYNOPSIS
        Puts a link to the complete release notes in front of the release notes of a module manifest.

    .DESCRIPTION
        The PowerShell Gallery takes only short release notes, so the build cuts them off after 10,000 characters, in
        the middle of a word. The link leads to the complete ones, and shortened notes end after a whole line.

    .PARAMETER ManifestPath
        The path of the built manifest.

    .PARAMETER Uri
        The address of the complete release notes.

    .PARAMETER MaxLength
        The most characters the notes can have.

    .EXAMPLE
        Add-ReleaseNotesLink -ManifestPath ./output/module/Notion/1.0.0/Notion.psd1 -Uri 'https://github.com/fasteiner/Notion/releases'
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$ManifestPath,

        [Parameter(Mandatory = $true)]
        [string]$Uri,

        [Parameter()]
        [int]$MaxLength = 10000
    )

    $property = 'PrivateData.PSData.ReleaseNotes'
    $link = "Complete release notes: $Uri"
    $notes = [string](Get-Metadata -Path $ManifestPath -PropertyName $property)
    if ($notes.StartsWith($link))
    {
        return
    }
    # Notes with exactly the most characters were cut off as well
    $end = "`n`n(shortened)"
    $room = $MaxLength - $link.Length - 2
    if ($notes.Length -ge $room)
    {
        $notes = $notes.Substring(0, $room - $end.Length)
        $lastLine = $notes.LastIndexOf("`n")
        if ($lastLine -gt 0)
        {
            $notes = $notes.Substring(0, $lastLine)
        }
        $notes = $notes.TrimEnd() + $end
    }
    Update-Metadata -Path $ManifestPath -PropertyName $property -Value "$link`n`n$notes"
}
