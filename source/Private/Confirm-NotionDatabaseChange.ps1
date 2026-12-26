function Confirm-NotionDatabaseChange
{
    <#
    .SYNOPSIS
        Checks and confirms the change of a database or a data source.

    .DESCRIPTION
        Warns about properties that cannot be sent, asks before properties are removed and before the object goes to the
        trash, and applies -WhatIf and -Confirm of the calling command. Returns the body of the request without what
        was declined, or nothing if there is nothing left to send. All messages come in the name of the calling command.

    .PARAMETER Cmdlet
        The $PSCmdlet of the calling command.

    .PARAMETER Kind
        What is changed: "database" or "data source".

    .PARAMETER Id
        The id of the database or the data source.

    .PARAMETER Body
        The fields to change, without the properties.

    .PARAMETER Property
        The properties to add, to change or to remove.

    .PARAMETER Request
        What $Property.ToRequest() returned. The calling command converts it, because a definition that cannot be sent
        throws there, and the error has to come with the id and the name of that command.

    .PARAMETER Answer
        A hashtable that the calling command creates in its begin block: "Yes to All" counts for the whole pipeline.

    .EXAMPLE
        $body = Confirm-NotionDatabaseChange -Cmdlet $PSCmdlet -Kind 'database' -Id $DatabaseId -Body $body -Property $properties -Request $properties.ToRequest() -Answer $answer

        Returns what can be sent.

    .OUTPUTS
        [hashtable]
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSShouldProcess', '', Justification = 'Asks in the name of the calling command.')]
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true, HelpMessage = "The PSCmdlet of the calling command")]
        [System.Management.Automation.PSCmdlet]$Cmdlet,

        [Parameter(Mandatory = $true, HelpMessage = "What is changed, for example database")]
        [string]$Kind,

        [Parameter(Mandatory = $true, HelpMessage = "The id of what is changed")]
        [string]$Id,

        [Parameter(Mandatory = $true, HelpMessage = "The fields to change")]
        [hashtable]$Body,

        [Parameter(Mandatory = $true, HelpMessage = "The properties to change")]
        [AllowEmptyCollection()]
        [notion_databaseproperties]$Property,

        [Parameter(Mandatory = $true, HelpMessage = "The converted properties")]
        [AllowEmptyCollection()]
        [hashtable]$Request,

        [Parameter(Mandatory = $true, HelpMessage = "The answers so far")]
        [hashtable]$Answer
    )

    $skipped = $Property.GetSkipped()
    if ($skipped)
    {
        Write-Warning "These properties cannot be changed with this module: $(($skipped | Sort-Object) -join ', ')"
    }
    if ($Body.Count -eq 0 -and $Request.get_Count() -eq 0)
    {
        $Cmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                [System.ArgumentException]::new("There is nothing to change for the $Kind $Id."),
                'NothingToChange', [System.Management.Automation.ErrorCategory]::InvalidArgument, $Id))
        return
    }

    $Answer.PropertyAnswer ??= @{}
    $Answer.TrashAnswer ??= @{}
    foreach ($name in $Property.GetRemovals())
    {
        if (-not (Confirm-NotionHighImpact -Cmdlet $Cmdlet -Target "Property '$name' of $Kind $Id" -Action 'Remove the property and all its values' -Answer $Answer.PropertyAnswer))
        {
            $Request.Remove($name)
        }
    }
    if ($Request.get_Count() -gt 0)
    {
        $Body.properties = $Request
    }
    if ($Body.Count -eq 0)
    {
        return
    }
    $target = $Kind.Substring(0, 1).ToUpperInvariant() + $Kind.Substring(1) + " $Id"
    if ($Body.in_trash -and -not (Confirm-NotionHighImpact -Cmdlet $Cmdlet -Target $target -Action 'Move to trash' -Answer $Answer.TrashAnswer))
    {
        return
    }
    $changes = ($Body.Keys.Where({ -not ($_ -eq 'in_trash' -and $Body.in_trash) }) | Sort-Object) -join ', '
    if ($changes -and -not $Cmdlet.ShouldProcess($target, "Change $changes"))
    {
        return
    }
    return $Body
}
