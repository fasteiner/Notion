function ConvertTo-NotionPageRequest
{
    <#
    .SYNOPSIS
        Converts title, properties, icon and cover of a page into the form the API expects in a request.

    .DESCRIPTION
        New-NotionPage and Update-NotionPage share this part of the request. The result contains only what was
        given. A value that cannot be used throws, a property that cannot be sent is named in a warning.
        The given objects are not changed.

    .PARAMETER Properties
        The properties of the page: the name of the property and its value.

    .PARAMETER Title
        The title of the page. It replaces the title property, whatever its name is.
        An empty text clears the title, $null is the same as not given.

    .PARAMETER Icon
        The icon of the page. $null removes it.

    .PARAMETER Cover
        The cover of the page. $null removes it.

    .PARAMETER TitleOnly
        For a page below a page, which has only a title: other properties are left out with a warning.

    .EXAMPLE
        $body = ConvertTo-NotionPageRequest -Title 'Avocado' -Icon $null

    .OUTPUTS
        [hashtable]
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter()]
        [AllowNull()]
        [hashtable]$Properties,

        [Parameter()]
        [AllowNull()]
        [AllowEmptyString()]
        [AllowEmptyCollection()]
        [object[]]$Title,

        [Parameter()]
        [AllowNull()]
        [object]$Icon,

        [Parameter()]
        [AllowNull()]
        [object]$Cover,

        [Parameter()]
        [switch]$TitleOnly
    )

    $body = @{}
    $pageProperties = [notion_pageproperties]::ConvertFromObject($Properties)
    $skipped = [System.Collections.Generic.List[string]]::new([string[]]@($pageProperties.GetSkipped()))
    # Case-sensitive like the names in Notion: "Title" can be a text next to the id "title"
    $request = [System.Collections.Specialized.OrderedDictionary]::new([System.StringComparer]::Ordinal)
    foreach ($entry in $pageProperties.ToRequest().GetEnumerator())
    {
        $request[$entry.Key] = $entry.Value
    }
    foreach ($entry in $pageProperties.GetEnumerator())
    {
        $isTitle = $entry.Value -is [notion_title_page_property]
        if ($isTitle -and $null -ne $Title)
        {
            $request.Remove($entry.Key)
            $null = $skipped.Remove($entry.Key)
        }
        elseif (-not $isTitle -and $TitleOnly -and $request.Contains($entry.Key))
        {
            $request.Remove($entry.Key)
            $skipped.Add($entry.Key)
        }
    }
    if ($null -ne $Title)
    {
        # The title property can have any name, but its id is always "title"
        $request['title'] = @{ title = @(ConvertTo-NotionTextRequest -Text $Title) }
    }
    if ($request.get_Count() -gt 0)
    {
        $body.properties = $request
    }
    if ($skipped.Count -gt 0)
    {
        Write-Warning "These properties cannot be set and were left out: $(($skipped | Sort-Object) -join ', ')"
    }

    if ($PSBoundParameters.ContainsKey('Icon'))
    {
        $body.icon = ConvertTo-NotionImageRequest -Value $Icon
    }
    if ($PSBoundParameters.ContainsKey('Cover'))
    {
        $body.cover = ConvertTo-NotionImageRequest -Value $Cover -Cover
    }
    return $body
}
