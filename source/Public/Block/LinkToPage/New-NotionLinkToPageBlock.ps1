function New-NotionLinkToPageBlock
{
    <#
    .SYNOPSIS
        Creates a new Notion block that links to a page, a database or a comment.

    .DESCRIPTION
        The New-NotionLinkToPageBlock function creates a link_to_page block. Exactly one target is given by its id:
        a page, a database or a comment.

    .PARAMETER PageId
        The id of the page the block links to. Databases and comments from the pipeline are linked as what they are.

    .PARAMETER DatabaseId
        The id of the database the block links to.

    .PARAMETER CommentId
        The id of the comment the block links to.

    .EXAMPLE
        New-NotionLinkToPageBlock -PageId "11111111-1111-4111-8111-111111111111"

        Creates a block that links to the page.

    .EXAMPLE
        New-NotionLinkToPageBlock -DatabaseId "22222222-2222-4222-8222-222222222222"

        Creates a block that links to the database.

    .EXAMPLE
        [PSCustomObject]@{ Id = "11111111-1111-4111-8111-111111111111" } | New-NotionLinkToPageBlock

        Creates a block that links to the page from the pipeline, for example the result of Get-NotionPage.

    .OUTPUTS
        [notion_link_to_page_block]

    .LINK
        https://developers.notion.com/reference/patch-block-children
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Creates an object, changes nothing in Notion')]
    [CmdletBinding(DefaultParameterSetName = "Page")]
    [OutputType([notion_link_to_page_block])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ParameterSetName = "Page", ValueFromPipelineByPropertyName = $true, HelpMessage = "The id of the page")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string] $PageId,

        [Parameter(Mandatory = $true, ParameterSetName = "Database", HelpMessage = "The id of the database")]
        [ValidateNotNullOrEmpty()]
        [string] $DatabaseId,

        [Parameter(Mandatory = $true, ParameterSetName = "Comment", HelpMessage = "The id of the comment")]
        [ValidateNotNullOrEmpty()]
        [string] $CommentId
    )

    process
    {
        # The id that belongs to the target of the parameter set
        $target = $PSCmdlet.ParameterSetName
        $id = switch ($target)
        {
            "Page" { $PageId }
            "Database" { $DatabaseId }
            "Comment" { $CommentId }
        }
        # Pages, databases and comments from the pipeline all have an id, but so has everything else in Notion
        if ($MyInvocation.ExpectingInput -and $PSItem.object)
        {
            $target = [string]$PSItem.object
            if ($target -notin "page", "database", "comment")
            {
                Write-Error "An object of the type '$target' cannot be the target of the link, only pages, databases and comments." -Category InvalidArgument -TargetObject $PSItem -RecommendedAction "Pass the page that contains it."
                return
            }
        }
        return [notion_link_to_page_block]::new("$($target.ToLowerInvariant())_id", $id)
    }
}
