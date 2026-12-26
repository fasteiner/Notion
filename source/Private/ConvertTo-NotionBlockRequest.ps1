function ConvertTo-NotionBlockRequest
{
    <#
    .SYNOPSIS
        Converts blocks into the form the API expects in a request.

    .DESCRIPTION
        Calls ToRequest() of every block. Blocks the API cannot create (child pages, child databases, link previews
        and unknown types) are left out, on every level, and a warning names their types.
        Another warning names blocks that have children in Notion which were not read.

    .PARAMETER Block
        The blocks to send, for example from New-NotionParagraphBlock or Get-NotionBlock.

    .EXAMPLE
        ConvertTo-NotionBlockRequest -Block $blocks

    .OUTPUTS
        PSCustomObject
    #>
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [notion_block[]] $Block
    )

    $skipped = [System.Collections.Generic.List[string]]::new()
    $notLoaded = [System.Collections.Generic.List[string]]::new()
    $open = [System.Collections.Generic.Queue[notion_block]]::new()
    foreach ($item in $Block)
    {
        $open.Enqueue($item)
    }
    while ($open.Count -gt 0)
    {
        $item = $open.Dequeue()
        if (-not $item.CanBeCreated())
        {
            $skipped.Add([string]($item.original_type ?? $item.type))
            continue
        }
        $children = $item.GetChildren()
        # The content of a synced copy belongs to the original, nothing is missing
        if ($item.has_children -and $children.Count -eq 0 -and -not $item.synced_block.synced_from)
        {
            $notLoaded.Add([string]$item.type)
        }
        foreach ($child in $children)
        {
            $open.Enqueue($child)
        }
    }
    if ($skipped.Count -gt 0)
    {
        Write-Warning "$($skipped.Count) block(s) left out, the Notion API cannot create them: $(($skipped | Sort-Object -Unique) -join ', ')"
    }
    if ($notLoaded.Count -gt 0)
    {
        Write-Warning "$($notLoaded.Count) block(s) are sent without their children, because these were not read: $(($notLoaded | Sort-Object -Unique) -join ', '). Get-NotionBlock reads a block with its children."
    }
    foreach ($item in $Block.Where({ $_.CanBeCreated() }))
    {
        $item.ToRequest()
    }
}
