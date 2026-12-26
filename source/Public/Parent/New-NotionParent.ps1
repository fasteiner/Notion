function New-NotionParent
{
    <#
    .SYNOPSIS
        Makes the parent of a page or a database from an ID.

    .DESCRIPTION
        The New-NotionParent function makes a parent object for commands such as New-NotionPage and
        New-NotionDatabase, when only the ID of the parent is known. Nothing is sent to Notion.
        A page or a database that was read can be given to these commands directly.

    .PARAMETER Type
        What the parent is: page_id, database_id, block_id or workspace.

    .PARAMETER Id
        The ID of the parent. Only a workspace has none.

    .EXAMPLE
        New-NotionParent -Type page_id -Id $pageId

        Makes a parent object for the page.

    .EXAMPLE
        New-NotionParent -Type workspace

        Makes a parent object for the top level of the workspace.

    .OUTPUTS
        [notion_parent]

    .LINK
        https://developers.notion.com/reference/parent-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([notion_parent])]
    param (
        [Parameter(Mandatory = $true, Position = 0, HelpMessage = "What the parent is")]
        [ValidateSet("database_id", "page_id", "workspace", "block_id")]
        [string]$Type,

        [Parameter(Position = 1, HelpMessage = "The ID of the parent")]
        [ValidateNotNullOrEmpty()]
        [string]$Id
    )

    if (-not $Id -and $Type -ne 'workspace')
    {
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
                [System.ArgumentException]::new("A parent of the type $Type needs -Id."),
                'IdMissing', [System.Management.Automation.ErrorCategory]::InvalidArgument, $Type))
    }
    return [notion_parent]::Create($Type, $Id)
}
