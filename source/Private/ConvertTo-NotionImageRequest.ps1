function ConvertTo-NotionImageRequest
{
    <#
    .SYNOPSIS
        Converts the value of -Icon or -Cover into the form the API expects in a request.

    .DESCRIPTION
        The commands for pages and databases accept an emoji, the URL of an image or an object as the icon, and
        a URL or a file object as the cover. $null stays $null, because that removes the icon or cover.
        Anything else throws, so that nothing gets lost.

    .PARAMETER Value
        The value that was given to -Icon or -Cover.

    .PARAMETER Cover
        The value is a cover: a text is always a URL and never an emoji.

    .EXAMPLE
        $body.icon = ConvertTo-NotionImageRequest -Value $Icon

    .EXAMPLE
        $body.cover = ConvertTo-NotionImageRequest -Value $Cover -Cover

    .OUTPUTS
        [PSCustomObject]
    #>
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param (
        [Parameter(Mandatory = $true, Position = 0)]
        [AllowNull()]
        [object]$Value,

        [Parameter()]
        [switch]$Cover
    )

    if ($null -eq $Value)
    {
        return $null
    }
    $image = if (-not $Cover)
    {
        [notion_icon]::ConvertFromObject($Value)
    }
    elseif ($Value -is [string])
    {
        [notion_external_file]::new($Value)
    }
    else
    {
        [notion_file]::ConvertFromObject($Value)
    }
    # An icon of an unknown type can be read, but not sent
    if (-not $image -or "$($image.type)" -eq 'unsupported')
    {
        throw "The $($Cover ? 'cover' : 'icon') cannot be used."
    }
    if ($image -is [notion_file])
    {
        return $image.ToIconRequest()
    }
    return $image | Remove-NullValuesFromObject
}
