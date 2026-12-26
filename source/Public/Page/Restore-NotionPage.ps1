function Restore-NotionPage
{
    <#
    .SYNOPSIS
        Brings a Notion page back from the trash.

    .DESCRIPTION
        The Restore-NotionPage function takes a page out of the trash.
        Notion does not allow this for pages at the top level of a workspace; restore them in the Notion app.

    .PARAMETER PageId
        The ID of the page to restore. Pages can be piped in.

    .INPUTS
        [notion_page], [string]

    .OUTPUTS
        [notion_page]
        The restored page. Nothing with -WhatIf, and nothing if the request failed.

    .EXAMPLE
        Restore-NotionPage -PageId "12345678-90ab-cdef-1234-567890abcdef"

        Brings the page back.

    .EXAMPLE
        $page = Remove-NotionPage -PageId "12345678-90ab-cdef-1234-567890abcdef"
        $page | Restore-NotionPage

        Brings a page back that was just removed.

    .LINK
        https://developers.notion.com/reference/trash-page
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    [OutputType([notion_page])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the page to restore")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$PageId
    )

    process
    {
        if (-not $PSCmdlet.ShouldProcess("Page $PageId", "Restore from trash"))
        {
            return
        }
        $response = Invoke-NotionApiCall -method PATCH -uri "/pages/$PageId" -body @{ in_trash = $false }
        if ($null -ne $response)
        {
            [notion_page]::ConvertFromObject($response)
        }
    }
}
