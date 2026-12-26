function Remove-NotionPage
{
    <#
    .SYNOPSIS
        Moves a Notion page to the trash.

    .DESCRIPTION
        The Remove-NotionPage function moves a page to the trash. Restore-NotionPage brings it back.
        For Notion, archiving a page and moving it to the trash is the same.

    .PARAMETER PageId
        The ID of the page to remove. Pages can be piped in.

    .INPUTS
        [notion_page], [string]

    .OUTPUTS
        [notion_page]
        The page in the trash. Nothing with -WhatIf, and nothing if the request failed.

    .EXAMPLE
        Remove-NotionPage -PageId "12345678-90ab-cdef-1234-567890abcdef"

        Moves the page to the trash after a confirmation.

    .EXAMPLE
        Get-NotionPage -PageId "12345678-90ab-cdef-1234-567890abcdef" | Remove-NotionPage -Confirm:$false

        Moves the piped page to the trash without asking.

    .LINK
        https://developers.notion.com/reference/trash-page
    #>
    [Alias('Move-NotionPageToArchive')]
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    [OutputType([notion_page])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the page to remove")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$PageId
    )

    process
    {
        if (-not $PSCmdlet.ShouldProcess("Page $PageId", "Move to trash"))
        {
            return
        }
        $response = Invoke-NotionApiCall -method PATCH -uri "/pages/$PageId" -body @{ in_trash = $true }
        if ($null -ne $response)
        {
            [notion_page]::ConvertFromObject($response)
        }
    }
}
