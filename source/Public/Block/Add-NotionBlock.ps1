function Add-NotionBlock
{
    <#
    .SYNOPSIS
        Adds blocks to a page or to another block.

    .DESCRIPTION
        Adds blocks at the end of a page or block, at its beginning or after one of its blocks.
        What does not fit into one request (more than 100 blocks, for example) is sent in several. If one of them fails, the blocks
        of the requests before it stay in Notion. They are returned, and an error says how many there are.
        With -ErrorAction Stop they are in the TargetObject of the error.
        Blocks the API cannot create, for example child pages, are left out with a warning.

    .PARAMETER PageId
        The id of the page that gets the blocks.

    .PARAMETER Page
        The page, for example from Get-NotionPage.

    .PARAMETER BlockId
        The id of a block that gets the blocks as its children.

    .PARAMETER Block
        The blocks to add, for example from New-NotionParagraphBlock.

    .PARAMETER Position
        Start or End (default) of the page or block.

    .PARAMETER After
        The id of the block after which the new blocks are inserted.

    .PARAMETER Silent
        Nobody gets a notification about the change.

    .EXAMPLE
        New-NotionParagraphBlock -RichText "Hello, Notion!" | Add-NotionBlock -PageId $pageId

        Adds a paragraph at the end of a page.

    .EXAMPLE
        $blocks = @(
            New-NotionHeadingBlock -RichText "News" -Level 1
            New-NotionParagraphBlock -RichText "This stands at the top."
        )
        Add-NotionBlock -PageId $pageId -Block $blocks -Position Start -Silent

        Inserts two blocks at the beginning of a page, without notifications.

    .OUTPUTS
        notion_block

    .LINK
        https://developers.notion.com/reference/patch-block-children
    #>
    [Alias('Add-NotionBlockToPage')]
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'Medium', DefaultParameterSetName = 'PageId')]
    [OutputType([notion_block])]
    param (
        [Parameter(Mandatory, Position = 0, ParameterSetName = 'PageId')]
        [ValidateNotNullOrEmpty()]
        [string]$PageId,

        [Parameter(Mandatory, ParameterSetName = 'Page')]
        [ValidateNotNull()]
        [notion_page]$Page,

        [Parameter(Mandatory, ParameterSetName = 'BlockId')]
        [ValidateNotNullOrEmpty()]
        [string]$BlockId,

        [Parameter(Mandatory, Position = 1, ValueFromPipeline)]
        [ValidateNotNull()]
        [notion_block[]]$Block,

        [Parameter()]
        [ValidateSet('Start', 'End')]
        [string]$Position = 'End',

        [Parameter()]
        [ValidateNotNullOrEmpty()]
        [string]$After,

        [Parameter()]
        [switch]$Silent
    )

    begin
    {
        if ($After -and $PSBoundParameters.ContainsKey('Position'))
        {
            $exception = [System.ArgumentException]::new('Position and After cannot be used together.')
            $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new($exception, 'PositionAndAfter', 'InvalidArgument', $After))
        }
        $blocks = [System.Collections.Generic.List[notion_block]]::new()
    }

    process
    {
        $blocks.AddRange($Block)
    }

    end
    {
        $parentId = switch ($PSCmdlet.ParameterSetName)
        {
            'Page' { $Page.id }
            'PageId' { $PageId }
            'BlockId' { $BlockId }
        }
        $children = @(ConvertTo-NotionBlockRequest -Block $blocks)
        if ($children.Count -eq 0 -or -not $PSCmdlet.ShouldProcess($parentId, "Add $($children.Count) block(s)"))
        {
            return
        }

        $options = @{}
        if ($After)
        {
            $options.position = @{ type = 'after_block'; after_block = @{ id = $After } }
        }
        elseif ($Position -eq 'Start')
        {
            $options.position = @{ type = 'start' }
        }
        if ($Silent)
        {
            $options.notifications = @{ mode = 'silent' }
        }
        $result = Send-NotionBlockRequest -ParentId $parentId -Children $children -Option $options
        # First what has been added, then the error: it may be a terminating one
        foreach ($item in $result.Added)
        {
            [notion_block]::ConvertFromObject($item)
        }
        if ($result.Added.Count -eq 0 -and $result.Cause)
        {
            $PSCmdlet.ThrowTerminatingError($result.Cause)
        }
        if ($result.Added.Count -gt 0 -and $result.Problem)
        {
            Write-Error -Message ("$($result.Problem) $($result.Cause)".Trim()) -Category WriteError -TargetObject $result.Added.ToArray() -RecommendedAction 'Solve the problem and add only the missing blocks. TargetObject of this error has the blocks that were added.'
        }
    }
}
