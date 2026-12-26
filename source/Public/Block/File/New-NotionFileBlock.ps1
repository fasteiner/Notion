function New-NotionFileBlock
{
    <#
    .SYNOPSIS
        Creates a file block.

    .DESCRIPTION
        Creates the object of a file block, from a URL or from a file object.
        Add-NotionBlock or New-NotionPage sends it to Notion. Without parameters the block is empty.

    .PARAMETER Url
        The address of the file.

    .PARAMETER Name
        The name Notion shows for the file.

    .PARAMETER Caption
        The caption: a string or rich text objects.

    .PARAMETER ExpiryTime
        The date and time when the URL of a file hosted by Notion expires.

    .PARAMETER File
        A file object (see New-NotionFile) or a hashtable of the same form.

    .EXAMPLE
        New-NotionFileBlock -Url "https://example.com/report.xlsx" -Name "report.xlsx" -Caption "Numbers of May"

        Creates a block with a name and a caption.

    .OUTPUTS
        notion_file_block

    .LINK
        https://developers.notion.com/reference/block#file
    #>
    [CmdletBinding(DefaultParameterSetName = 'None')]
    [OutputType([notion_file_block])]
    param (
        [Parameter(Mandatory, Position = 0, ParameterSetName = 'Url')]
        [ValidateNotNullOrEmpty()]
        [string]$Url,

        [Parameter(ParameterSetName = 'Url')]
        [string]$Name,

        [Parameter(ParameterSetName = 'Url')]
        [object]$Caption,

        [Parameter(ParameterSetName = 'Url')]
        [object]$ExpiryTime,

        [Parameter(Mandatory, ValueFromPipeline, ParameterSetName = 'File')]
        [ValidateNotNull()]
        [object]$File
    )

    process
    {
        if ($PSCmdlet.ParameterSetName -eq 'Url')
        {
            $type = $ExpiryTime ? 'file' : 'external'
            $File = [notion_file]::Create($type, $Name, $Caption, $Url, $ExpiryTime)
        }
        if ($null -eq $File)
        {
            return [notion_file_block]::new()
        }
        [notion_file_block]::new($File)
    }
}
