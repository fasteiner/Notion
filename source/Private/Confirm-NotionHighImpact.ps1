function Confirm-NotionHighImpact
{
    <#
    .SYNOPSIS
        Asks before something is deleted by a command that usually only changes something.

    .DESCRIPTION
        A command has one ConfirmImpact. A command that changes something has a medium one and does not ask by
        default. If it is about to delete something as well, it asks here.

        -WhatIf and -Confirm of the calling command apply as always. "Yes to All" and "No to All" are kept in
        -Answer, so a command asks only once for many objects.

    .PARAMETER Cmdlet
        $PSCmdlet of the calling command.

    .PARAMETER Target
        What the action is about, for example "Page 1234".

    .PARAMETER Action
        What will happen to it, for example "Delete all blocks".

    .PARAMETER Answer
        A hashtable that the calling command creates in its begin block and passes on each time.

    .EXAMPLE
        if (-not (Confirm-NotionHighImpact -Cmdlet $PSCmdlet -Target "Page $PageId" -Action 'Delete all blocks' -Answer $answer)) { return }

    .OUTPUTS
        [bool]
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSShouldProcess', '', Justification = 'Asks in the name of the calling command.')]
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $true)]
        [object]$Cmdlet,

        [Parameter(Mandatory = $true)]
        [string]$Target,

        [Parameter(Mandatory = $true)]
        [string]$Action,

        [Parameter(Mandatory = $true)]
        [hashtable]$Answer
    )

    # -WhatIf, -Confirm and -Confirm:$false of the calling command arrive here as preferences.
    # Then the command itself does the right thing, and PowerShell remembers "Yes to All".
    if ($WhatIfPreference -or $ConfirmPreference -ne 'High')
    {
        return $Cmdlet.ShouldProcess($Target, $Action)
    }
    $yesToAll = [bool]$Answer.YesToAll
    $noToAll = [bool]$Answer.NoToAll
    $confirmed = $Cmdlet.ShouldContinue("$($Action): $Target", 'Confirm', [ref]$yesToAll, [ref]$noToAll)
    $Answer.YesToAll = $yesToAll
    $Answer.NoToAll = $noToAll
    return $confirmed
}
