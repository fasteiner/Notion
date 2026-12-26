function ConvertTo-NotionBlockRequest
{
    <#
    .SYNOPSIS
        Converts blocks into the form the API expects in a request.

    .DESCRIPTION
        Calls ToRequest() of every block. Blocks the API cannot create (child pages, child databases, link previews
        and unknown types) are left out, on every level, and a warning names their types.

    .PARAMETER Block
        The blocks to send.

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
        foreach ($child in $item.GetChildren())
        {
            $open.Enqueue($child)
        }
    }
    if ($skipped.Count -gt 0)
    {
        Write-Warning "$($skipped.Count) block(s) left out, the Notion API cannot create them: $(($skipped | Sort-Object -Unique) -join ', ')"
    }
    foreach ($item in $Block.Where({ $_.CanBeCreated() }))
    {
        $item.ToRequest()
    }
}
