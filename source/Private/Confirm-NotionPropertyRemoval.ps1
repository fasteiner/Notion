function Confirm-NotionPropertyRemoval
{
    <#
    .SYNOPSIS
    Asks whether a property may be removed from a Notion database.

    .DESCRIPTION
    Removing a property deletes the column and its values on every page of the database. A command that
    only changes something asks with a medium impact. If one of its changes removes a property, it asks
    here with a high impact. -WhatIf and -Confirm of the calling command apply here as well.

    .PARAMETER DatabaseId
    The ID of the database that would lose the property.

    .PARAMETER Property
    The name or ID of the property that would be removed.

    .EXAMPLE
    if (Confirm-NotionPropertyRemoval -DatabaseId $DatabaseId -Property 'Score') { $properties.MarkForRemoval('Score') }

    Marks the property for removal only after a yes.

    .OUTPUTS
    [bool]
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $true, Position = 0)]
        [string]$DatabaseId,

        [Parameter(Mandatory = $true, Position = 1)]
        [string]$Property
    )

    return $PSCmdlet.ShouldProcess("Property '$Property' of database $DatabaseId", 'Remove the property and all its values')
}
