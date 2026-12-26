function Remove-NotionBlock
{
    <#
    .SYNOPSIS
        Moves a block to the trash.

    .DESCRIPTION
        Moves a block and its children to the trash. It can be restored in Notion.

    .PARAMETER BlockId
        The id of the block to remove.

    .PARAMETER Block
        The block, for example from Get-NotionBlock.

    .EXAMPLE
        Remove-NotionBlock -BlockId $blockId

        Moves the block to the trash after a confirmation.

    .EXAMPLE
        Get-NotionBlockChildren -BlockId $pageId | Remove-NotionBlock -Confirm:$false

        Empties a page without asking.

    .OUTPUTS
        notion_block

    .LINK
        https://developers.notion.com/reference/delete-a-block
    #>
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High', DefaultParameterSetName = 'ById')]
    [OutputType([notion_block])]
    param (
        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName, ParameterSetName = 'ById')]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$BlockId,

        [Parameter(Mandatory, ValueFromPipeline, ParameterSetName = 'ByObject')]
        [ValidateNotNull()]
        [notion_block]$Block
    )

    process
    {
        $target = $PSCmdlet.ParameterSetName -eq 'ByObject' ? $Block.id : $BlockId
        if (-not $PSCmdlet.ShouldProcess($target, 'Move block to trash'))
        {
            return
        }
        $response = Invoke-NotionApiCall -Uri "/blocks/$target" -Method DELETE
        if ($null -eq $response)
        {
            return   # Invoke-NotionApiCall already wrote the error
        }
        [notion_block]::ConvertFromObject($response)
    }
}
