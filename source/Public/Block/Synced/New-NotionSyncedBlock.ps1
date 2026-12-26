function New-NotionSyncedBlock
{
    <#
    .SYNOPSIS
        Creates a new Notion synced block, an original or a copy.

    .DESCRIPTION
        The content of a synced block appears in several places and is changed in all of them at once.
        Without -SyncedFrom the block is an original that holds the content. With -SyncedFrom it is a copy that
        shows the content of an original. The original must be on a page before it can be copied.

    .PARAMETER Children
        The blocks inside the original.

    .PARAMETER SyncedFrom
        The source of the copy: a synced block that was read from Notion, or the id of the original.
        For the copy of a copy, the original is used.

    .EXAMPLE
        New-NotionSyncedBlock -Children (New-NotionParagraphBlock -RichText "Shared text")

        Creates an original with one paragraph.

    .EXAMPLE
        New-NotionSyncedBlock -SyncedFrom "11111111-1111-4111-8111-111111111111"

        Creates a copy of the original with this id.

    .OUTPUTS
        notion_synced_block

    .LINK
        https://developers.notion.com/reference/block#synced-block
    #>
    [CmdletBinding(DefaultParameterSetName = "Original")]
    [OutputType([notion_synced_block])]
    param (
        [Parameter(ParameterSetName = "Original", HelpMessage = "The blocks inside the original")]
        [object[]] $Children,

        [Parameter(ParameterSetName = "Copy", Mandatory = $true, ValueFromPipeline = $true, HelpMessage = "The synced block to copy, or its id")]
        [object] $SyncedFrom
    )

    process
    {
        if ($PSCmdlet.ParameterSetName -eq "Copy")
        {
            return [notion_synced_block]::CreateCopy($SyncedFrom)
        }
        $block = [notion_synced_block]::new()
        $block.AddChildren($Children)
        return $block
    }
}
