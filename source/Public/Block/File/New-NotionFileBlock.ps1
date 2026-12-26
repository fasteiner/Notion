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
    [CmdletBinding(DefaultParameterSetName = 'Url')]
    [OutputType([notion_file_block])]
    param (
        [Parameter(Position = 0, ParameterSetName = 'Url')]
        [ValidatePattern('^https?://', ErrorMessage = "'{0}' is neither a file nor a URL. A URL starts with http:// or https://, a file goes to -File.")]
        [string]$Url,

        [Parameter(ParameterSetName = 'Url')]
        [string]$Name,

        [Parameter(ParameterSetName = 'Url')]
        [object]$Caption,

        [Parameter(ParameterSetName = 'Url')]
        [object]$ExpiryTime,

        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ParameterSetName = 'File')]
        [ValidateNotNull()]
        [object]$File
    )

    process
    {
        if ($PSCmdlet.ParameterSetName -eq 'File')
        {
            $block = [notion_file_block]::new((ConvertTo-NotionBlockFile -Value $File -Type file))
            $block.SetNotGivenParameters($PSBoundParameters)
            return $block
        }
        if ($Url)
        {
            $type = $ExpiryTime ? 'file' : 'external'
            $block = [notion_file_block]::new([notion_file]::Create($type, $Name, $Caption, $Url, $ExpiryTime))
            $block.SetNotGivenParameters($PSBoundParameters)
            return $block
        }
        if ($Name -or $Caption -or $ExpiryTime)
        {
            throw [System.ArgumentException]::new('A file block needs -Url or -File.')
        }
        [notion_file_block]::new()
    }
}
