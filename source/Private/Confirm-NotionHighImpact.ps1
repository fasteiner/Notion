function Confirm-NotionHighImpact
{
    <#
    .SYNOPSIS
        Asks before something is deleted by a command that usually only changes something.

    .DESCRIPTION
        A command has one ConfirmImpact. A command that changes something has a medium one and does not ask by
        default. If it is about to delete something as well, it asks here with a high impact.
        -WhatIf and -Confirm of the calling command apply here too.

    .PARAMETER Target
        What the action is about, for example "Page 1234".

    .PARAMETER Action
        What will happen to it, for example "Erase the content".

    .EXAMPLE
        if (-not (Confirm-NotionHighImpact -Target "Page $PageId" -Action 'Erase the content')) { return }

    .OUTPUTS
        [bool]
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $true, Position = 0)]
        [string]$Target,

        [Parameter(Mandatory = $true, Position = 1)]
        [string]$Action
    )

    return $PSCmdlet.ShouldProcess($Target, $Action)
}
