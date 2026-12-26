function New-NotionSyncedBlock
{
    <#
    .SYNOPSIS
        Creates a synced block, or a copy of one.

    .DESCRIPTION
        Creates the object of a synced block. The original has the content, a copy shows the content of its original.
        Add-NotionBlock or New-NotionPage sends it to Notion.

    .PARAMETER Children
        The blocks inside the original.

    .PARAMETER SyncedFrom
        The id of the original synced block, for a copy.

    .EXAMPLE
        New-NotionSyncedBlock -Children (New-NotionParagraphBlock -RichText "The same everywhere")

        Creates an original synced block.

    .EXAMPLE
        New-NotionSyncedBlock -SyncedFrom "12345678-1234-1234-1234-123456789abc"

        Creates a copy of the synced block with this id.

    .OUTPUTS
        notion_synced_block

    .LINK
        https://developers.notion.com/reference/block#synced-block
    #>
    [CmdletBinding(DefaultParameterSetName = 'Original')]
    [OutputType([notion_synced_block])]
    param (
        [Parameter(ParameterSetName = 'Original')]
        [notion_block[]]$Children,

        [Parameter(Mandatory, ParameterSetName = 'Copy')]
        [ValidateNotNullOrEmpty()]
        [string]$SyncedFrom
    )

    if ($PSCmdlet.ParameterSetName -eq 'Copy')
    {
        return [notion_synced_block]::new(@{ block_id = $SyncedFrom })
    }
    $block = [notion_synced_block]::new()
    if ($Children)
    {
        $block.AddChildren($Children)
    }
    $block
}
