function Update-NotionBlock
{
    <#
    .SYNOPSIS
        Updates a block in Notion.

    .DESCRIPTION
        Replaces the content of a block. The children of the block are not changed, see Add-NotionBlock and Remove-NotionBlock.

    .PARAMETER BlockId
        The id of the block to update.

    .PARAMETER Properties
        The new content, for example @{ paragraph = @{ rich_text = @(...) } }.

    .PARAMETER Block
        A changed block, for example from Get-NotionBlock.

    .EXAMPLE
        Update-NotionBlock -BlockId $blockId -Properties @{ to_do = @{ checked = $true } }

        Checks a to-do.

    .EXAMPLE
        $block = New-NotionParagraphBlock -RichText "New text"
        $block.id = $blockId
        $block | Update-NotionBlock

        Replaces the text of a paragraph.

    .OUTPUTS
        notion_block

    .LINK
        https://developers.notion.com/reference/update-a-block
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium')]
    [OutputType([notion_block])]
    param (
        [Parameter(Mandatory, Position = 0, ParameterSetName = 'ById')]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$BlockId,

        [Parameter(Mandatory, Position = 1, ParameterSetName = 'ById')]
        [hashtable]$Properties,

        [Parameter(Mandatory, ValueFromPipeline, ParameterSetName = 'ByObject')]
        [ValidateNotNull()]
        [notion_block]$Block
    )

    process
    {
        $id = $BlockId
        $body = $Properties
        if ($PSCmdlet.ParameterSetName -eq 'ByObject')
        {
            $id = $Block.id
            $type = [string]$Block.type
            # The children have their own endpoint, the width of a table is fixed when it is created.
            # The API rejects the kind of a file, and a file hosted by Notion.
            $body = @{
                $type    = $Block.ToRequest().$type | Select-Object -Property * -ExcludeProperty children, table_width, type, file
                in_trash = $Block.in_trash
            }
        }
        if (-not $PSCmdlet.ShouldProcess($id, 'Update block'))
        {
            return
        }
        $response = Invoke-NotionApiCall -Uri "/blocks/$id" -Method PATCH -Body $body
        if ($null -eq $response)
        {
            return   # Invoke-NotionApiCall already wrote the error
        }
        [notion_block]::ConvertFromObject($response)
    }
}
