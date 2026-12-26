function New-NotionImageBlock
{
    <#
    .SYNOPSIS
        Creates an image block.

    .DESCRIPTION
        Creates the object of an image block, from a URL or from a file object.
        Add-NotionBlock or New-NotionPage sends it to Notion.

    .PARAMETER Url
        The public address of the file.

    .PARAMETER Caption
        The caption: a string or rich text objects.

    .PARAMETER File
        A file object (see New-NotionFile), a hashtable of the same form, or an object with the file in its property "image".

    .EXAMPLE
        New-NotionImageBlock -Url "https://example.com/example.png" -Caption "Example"

        Creates a block with a caption.

    .EXAMPLE
        $file = New-NotionFile -Type external -Url "https://example.com/example.png"
        New-NotionImageBlock -File $file

        Creates a block from a file object.

    .OUTPUTS
        notion_image_block

    .LINK
        https://developers.notion.com/reference/block#image
    #>
    [CmdletBinding(DefaultParameterSetName = 'Url')]
    [OutputType([notion_image_block])]
    param (
        [Parameter(Mandatory, Position = 0, ParameterSetName = 'Url')]
        [ValidatePattern('^https?://', ErrorMessage = "'{0}' is neither a file nor a URL. A URL starts with http:// or https://, a file goes to -File.")]
        [string]$Url,

        [Parameter(ParameterSetName = 'Url')]
        [object]$Caption,

        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ParameterSetName = 'File')]
        [ValidateNotNull()]
        [Alias('InputObject')]
        [object]$File
    )

    process
    {
        if ($PSCmdlet.ParameterSetName -eq 'Url')
        {
            $File = [notion_file]::Create('external', $null, $Caption, $Url, $null)
        }
        $block = [notion_image_block]::ConvertFromObject(@{ image = (ConvertTo-NotionBlockFile -Value $File -Type image) })
        $block.SetNotGivenParameters($PSBoundParameters)
        $block
    }
}
