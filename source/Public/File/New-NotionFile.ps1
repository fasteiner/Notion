function New-NotionFile
{
    <#
    .SYNOPSIS
        Creates a file object.

    .DESCRIPTION
        Creates the object for a file, for example for an image, a video or the cover of a page.
        The API accepts new files only as the type external, with the address of the file. The type file
        stands for a file hosted by Notion, as the API returns it.

    .PARAMETER Type
        external for a file on the internet, file for a file hosted by Notion.

    .PARAMETER Name
        The name of the file, as Notion shows it.

    .PARAMETER Caption
        The text below the file: a string or rich text objects.

    .PARAMETER Url
        The address of the file.

    .PARAMETER ExpiryTime
        The time until which the address of a file hosted by Notion is valid.

    .EXAMPLE
        New-NotionFile -Type external -Url "https://example.com/image.png"

        Creates a file with an address on the internet.

    .EXAMPLE
        New-NotionFile -Type external -Name "example.txt" -Caption "My caption" -Url "https://example.com/file.txt"

        Creates a file with a name and a caption.

    .EXAMPLE
        New-NotionFile -Type file -Name "example.txt" -Url "https://example.com/file.txt" -ExpiryTime "2025-12-31T23:59:59Z"

        Creates a file hosted by Notion.

    .OUTPUTS
        notion_file

    .LINK
        https://developers.notion.com/reference/file-object
    #>
    [CmdletBinding(DefaultParameterSetName = 'TypeOnly')]
    [OutputType([notion_file])]
    param (
        [Parameter(Mandatory, Position = 0)]
        [ValidateSet('file', 'external')]
        [string]$Type,

        [Parameter(ParameterSetName = 'TypeAndName', Mandatory, Position = 1)]
        [Parameter(ParameterSetName = 'TypeNameCaption', Mandatory, Position = 1)]
        [Parameter(ParameterSetName = 'WithUrl', Position = 1)]
        [string]$Name,

        [Parameter(ParameterSetName = 'TypeNameCaption', Mandatory, Position = 2)]
        [Parameter(ParameterSetName = 'WithUrl')]
        [object]$Caption,

        [Parameter(ParameterSetName = 'WithUrl', Mandatory, Position = 2)]
        [string]$Url,

        [Parameter(ParameterSetName = 'WithUrl')]
        [object]$ExpiryTime
    )

    switch ($PSCmdlet.ParameterSetName)
    {
        'WithUrl' { return [notion_file]::Create($Type, $Name, $Caption, $Url, $ExpiryTime) }
        'TypeNameCaption' { return [notion_file]::new($Type, $Name, $Caption) }
        'TypeAndName' { return [notion_file]::new($Type, $Name) }
        default { return [notion_file]::new($Type) }
    }
}
