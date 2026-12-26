function Update-NotionBlock
{
    <#
    .SYNOPSIS
        Updates a block in Notion.

    .DESCRIPTION
        Replaces the content of a block. The children of the block are not changed, see Add-NotionBlock and Remove-NotionBlock.

    .PARAMETER BlockId
        The id of the block.

    .PARAMETER Properties
        The new content, for example @{ paragraph = @{ rich_text = @(...) } }.

    .PARAMETER Block
        A changed block, for example from Get-NotionBlock.

    .EXAMPLE
        $block = Get-NotionBlock -BlockId "12345678-1234-1234-1234-123456789abc"
        $block.to_do.checked = $true
        $block | Update-NotionBlock

        Checks a to-do.

    .EXAMPLE
        Update-NotionBlock -BlockId "12345678-1234-1234-1234-123456789abc" -Properties @{ to_do = @{ checked = $true } }

        Does the same without reading the block.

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
            # The children have their own endpoint, the width of a table is fixed when it is created
            $body = @{
                $type    = $Block.ToRequest().$type | Select-Object -Property * -ExcludeProperty children, table_width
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
