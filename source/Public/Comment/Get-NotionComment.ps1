function Get-NotionComment
{
    <#
    .SYNOPSIS
        Retrieves the comments of a Notion page or block, or one comment by its id.

    .DESCRIPTION
        Lists the open (unresolved) comments of a page or a block, or retrieves a single comment.
        The comments of a page are the comments on the page itself, not the comments on its blocks:
        use -BlockId for those.
        The list is complete: Invoke-NotionApiCall follows the pages of the answer. Use -First to get fewer.
        The integration needs the capability "Read comments".

    .PARAMETER PageId
        The ID of the page whose comments are listed.

    .PARAMETER Page
        The page whose comments are listed, for example from Get-NotionPage. Accepts pipeline input.

    .PARAMETER BlockId
        The ID of the block whose comments are listed.

    .PARAMETER Block
        The block whose comments are listed, for example from Get-NotionBlock. Accepts pipeline input.

    .PARAMETER CommentId
        The ID of a single comment to retrieve.

    .PARAMETER First
        The number of comments to return at most. Default: all.

    .PARAMETER PageSize
        The number of comments Notion returns in one answer (1 to 100). It does not limit the result, -First does.

    .EXAMPLE
        Get-NotionComment -PageId "12345678-90ab-cdef-1234-567890abcdef"

        Lists the comments of a page.

    .EXAMPLE
        Get-NotionPageChildren -PageId $pageId | Where-Object type -eq "paragraph" | ForEach-Object { Get-NotionComment -Block $_ }

        Lists the comments on the paragraphs of a page.

    .EXAMPLE
        Get-NotionComment -CommentId "abcd1234-efgh-5678-ijkl-9012mnop3456"

        Retrieves one comment.

    .OUTPUTS
        [notion_comment]

    .LINK
        https://developers.notion.com/reference/list-comments

    .LINK
        https://developers.notion.com/reference/retrieve-comment
    #>
    [CmdletBinding(DefaultParameterSetName = "PageId")]
    [OutputType([notion_comment])]
    param (
        [Parameter(Mandatory = $true, ParameterSetName = "PageId", ValueFromPipeline = $true, HelpMessage = "The ID of the page whose comments are listed")]
        [ValidateNotNullOrEmpty()]
        [string]$PageId,

        [Parameter(Mandatory = $true, ParameterSetName = "Page", ValueFromPipeline = $true, HelpMessage = "The page whose comments are listed")]
        [notion_page]$Page,

        [Parameter(Mandatory = $true, ParameterSetName = "BlockId", HelpMessage = "The ID of the block whose comments are listed")]
        [ValidateNotNullOrEmpty()]
        [string]$BlockId,

        [Parameter(Mandatory = $true, ParameterSetName = "Block", ValueFromPipeline = $true, HelpMessage = "The block whose comments are listed")]
        [notion_block]$Block,

        [Parameter(Mandatory = $true, ParameterSetName = "CommentId", HelpMessage = "The ID of a single comment")]
        [ValidateNotNullOrEmpty()]
        [Alias("Id")]
        [string]$CommentId,

        [Parameter(ParameterSetName = "PageId", HelpMessage = "The number of comments to return at most")]
        [Parameter(ParameterSetName = "Page")]
        [Parameter(ParameterSetName = "BlockId")]
        [Parameter(ParameterSetName = "Block")]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$First,

        [Parameter(ParameterSetName = "PageId", HelpMessage = "The number of comments in one answer of Notion (1 to 100)")]
        [Parameter(ParameterSetName = "Page")]
        [Parameter(ParameterSetName = "BlockId")]
        [Parameter(ParameterSetName = "Block")]
        [ValidateRange(1, 100)]
        [int]$PageSize
    )

    process
    {
        if ($PSCmdlet.ParameterSetName -eq "CommentId")
        {
            $response = Invoke-NotionApiCall -Uri "/comments/$CommentId" -Method GET
        }
        else
        {
            # A page is a block for this endpoint: block_id takes the id of either.
            $id = switch ($PSCmdlet.ParameterSetName)
            {
                "PageId" { $PageId }
                "Page" { $Page.id }
                "BlockId" { $BlockId }
                "Block" { $Block.id }
            }
            $listParameters = @{ Uri = "/comments"; Method = "GET"; QueryParameter = @{ block_id = $id } }
            foreach ($name in "First", "PageSize")
            {
                if ($PSBoundParameters.ContainsKey($name))
                {
                    $listParameters[$name] = $PSBoundParameters[$name]
                }
            }
            $response = Invoke-NotionApiCall @listParameters
        }
        foreach ($item in @($response).Where({ $_.object -eq "comment" }))
        {
            [notion_comment]::ConvertFromObject($item)
        }
    }
}
