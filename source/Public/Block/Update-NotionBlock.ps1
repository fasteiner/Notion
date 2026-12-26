function Update-NotionBlock
{
    <#
    .SYNOPSIS
        Updates a block in Notion.

    .DESCRIPTION
        Replaces the content of a block. The children of the block are not changed, see Add-NotionBlock and Remove-NotionBlock.
        What a block object does not have, such as the color, stays as it is in Notion. For a block from a command such as
        New-NotionParagraphBlock this is every parameter that was not given; -Color default sets the color back.
        A block with text needs its text. To change only other fields, use BlockId and Properties, also to set a field
        back to its default if the object was made from a table without it. A block from Get-NotionBlock has all fields.

        A block object with an empty text empties the text in Notion. If the text comes from another command, read it first
        with -ErrorAction Stop and check it: a command that fails or finds nothing gives $null, which is an empty text.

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

        Replaces the text of a paragraph. The color stays.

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
            if ($Block -is [notion_unsupported_block])
            {
                # The API would answer with a long list of all types of blocks
                $type = $Block.original_type
                $reason = "The module does not know the type '$type'."
                if ([notion_block]::GetBlockClass($type))
                {
                    $reason = "The object is no complete block of the type '$type'."
                    try
                    {
                        [notion_block]::AssertContent($type, $Block.raw.$type, $true)
                    }
                    catch
                    {
                        $reason += " $($_.Exception.Message)"
                    }
                }
                $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                        [System.ArgumentException]::new("The block '$id' was not updated. $reason To change single fields, use -BlockId and -Properties."),
                        'BlockNotReadable', [System.Management.Automation.ErrorCategory]::InvalidArgument, $Block))
                return
            }
            $type = [string]$Block.type
            # The children have their own endpoint, the width of a table is fixed when it is created.
            # The API rejects the kind of a file, and a file hosted by Notion.
            $body = @{
                $type    = $Block.ToRequest().$type | Select-Object -Property * -ExcludeProperty (@('children', 'table_width', 'type', 'file') + $Block.GetNotGiven())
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
