function ConvertTo-NotionBlockRequest
{
    <#
    .SYNOPSIS
        Converts blocks into the form the API expects in a request.

    .DESCRIPTION
        Calls ToRequest() of every block. Blocks the API cannot create (child pages, child databases, link previews
        and unknown types) are left out, on every level, and a warning names their types.
        The same goes for files stored by Notion: the API returns their address, but does not accept it. A block with
        such an icon is sent without the icon, and a column that would be empty gets an empty paragraph.
        Another warning names blocks that have children in Notion which were not read. Tables, columns and tabs are left out
        then, because the API does not create them without children.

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
    $hosted = [System.Collections.Generic.List[string]]::new()
    $incomplete = [System.Collections.Generic.List[string]]::new()
    $icons = 0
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
            if ($item.IsHostedFile())
            {
                $hosted.Add([string]$item.type)
            }
            elseif ($item.IsIncomplete())
            {
                $incomplete.Add([string]$item.type)
            }
            else
            {
                $skipped.Add([string]($item.original_type ?? $item.type))
            }
            continue
        }
        if ($item."$($item.type)".icon -is [notion_hosted_file])
        {
            $icons++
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
    if ($hosted.Count -gt 0)
    {
        Write-Warning "$($hosted.Count) file(s) hosted by Notion left out, the Notion API does not accept their address: $(($hosted | Sort-Object -Unique) -join ', '). Upload them with Send-NotionFile or use an address on the internet."
    }
    if ($incomplete.Count -gt 0)
    {
        Write-Warning "$($incomplete.Count) block(s) left out, because their children were not read and the Notion API does not create them without: $(($incomplete | Sort-Object -Unique) -join ', '). Get-NotionBlock reads a block with its children."
    }
    if ($icons -gt 0)
    {
        Write-Warning "$icons block(s) are sent without their icon, because it is hosted by Notion and the Notion API does not accept its address."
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
