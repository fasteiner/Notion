function New-NotionParent
{
    <#
    .SYNOPSIS
        Creates a new Notion parent object.

    .DESCRIPTION
        This function creates a new instance of the notion_parent class.
        It says where a new page or database is created. All types except workspace need an ID.

    .PARAMETER Type
        The type of the parent (notion_parent_type) Values are: database_id, data_source_id, page_id, workspace, block_id.

    .PARAMETER Id
        The ID of the page, database or block. The workspace has none.

    .EXAMPLE
        New-NotionParent -Type "workspace"

        Creates the parent of a page at the top level of the workspace.

    .EXAMPLE
        New-NotionParent -Type "page_id" -Id "some-guid"

        Creates a Notion parent object with the type set to "page_id" and id set to "some-guid".

    .EXAMPLE
        New-NotionParent -Type "database_id" -Id "12345678-1234-1234-1234-123456789012"

        Creates a Notion parent object with the type set to "database_id" and id set to "12345678-1234-1234-1234-123456789012".

    .OUTPUTS
        [notion_parent]
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Creates an object, changes nothing in Notion')]
    [CmdletBinding()]
    [OutputType([notion_parent])]
    param (
        [Parameter(Mandatory = $true, Position = 0)]
        [ValidateSet("database_id", "data_source_id", "page_id", "workspace", "block_id")]
        [string]$Type,

        [Parameter(Position = 1)]
        [string]$Id
    )

    if (-not $Id -and $Type -ne "workspace")
    {
        $PSCmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
                [System.ArgumentException]::new("A parent of the type '$Type' needs -Id."),
                'ParentIdMissing', [System.Management.Automation.ErrorCategory]::InvalidArgument, $Type))
    }
    return [notion_parent]::Create([notion_parent_type]$Type, $Id)
}
