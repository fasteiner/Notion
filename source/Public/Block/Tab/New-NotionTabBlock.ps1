function New-NotionTabBlock
{
    <#
    .SYNOPSIS
        Creates a new Notion tab block with its tabs.

    .DESCRIPTION
        The New-NotionTabBlock function creates a tab block, a container that shows one of its tabs at a time. The
        tabs are created with New-NotionTab and can be passed as a parameter or through the pipeline.

    .PARAMETER Tab
        The tabs of the block in the order they are shown, created with New-NotionTab.

    .EXAMPLE
        New-NotionTabBlock -Tab (New-NotionTab -Title "Overview"), (New-NotionTab -Title "Details")

        Creates a tab block with two tabs.

    .EXAMPLE
        "Overview", "Details" | ForEach-Object { New-NotionTab -Title $_ } | New-NotionTabBlock

        Creates the same block through the pipeline.

    .OUTPUTS
        [notion_tab_block]

    .LINK
        https://developers.notion.com/reference/block#tab
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Creates an object, changes nothing in Notion')]
    [CmdletBinding()]
    [OutputType([notion_tab_block])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, HelpMessage = "The tabs, created with New-NotionTab")]
        [notion_paragraph_block[]] $Tab
    )

    begin
    {
        $block = [notion_tab_block]::new()
    }

    process
    {
        foreach ($item in $Tab)
        {
            $block.addTab($item)
        }
    }

    end
    {
        return $block
    }
}
