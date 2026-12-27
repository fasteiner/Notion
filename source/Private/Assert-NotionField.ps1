function Assert-NotionField
{
    <#
    .SYNOPSIS
        Throws when an object has no field with the name that is needed.

    .DESCRIPTION
        PowerShell returns $null for a field that does not exist. For Notion, $null means: clear the value. So a
        typing error in the name of a field would delete what is on the page. This function tells the two apart:
        a field that is there and $null is fine, a field that is missing is an error.

    .PARAMETER Value
        The object, for example @{ type = "number"; number = 5 }.

    .PARAMETER Name
        The name of the field, for example "number".

    .PARAMETER Known
        Fields that say nothing about the content. If the object has only these, nothing was lost and there is no
        error: a divider block, for example, needs only its type.

    .EXAMPLE
        Assert-NotionField -Value @{ type = "number"; value = 5 } -Name "number"

        Throws, because the field "number" is missing.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param (
        [Parameter(Mandatory = $true, HelpMessage = "The object to check")]
        [AllowNull()]
        [object]$Value,

        [Parameter(Mandatory = $true, HelpMessage = "The name of the field")]
        [string]$Name,

        [Parameter(HelpMessage = "Fields that are no content")]
        [string[]]$Known
    )

    $isDictionary = $Value -is [System.Collections.IDictionary]
    $names = @(if ($isDictionary) { $Value.get_Keys() } elseif ($null -ne $Value) { $Value.PSObject.Properties.Name })
    foreach ($key in $names)
    {
        # A table from ConvertFrom-Json -AsHashtable is case-sensitive: "Number" is there, but is not found as "number"
        if ($key -eq $Name -and ($key -ceq $Name -or $null -eq ($isDictionary ? $Value[$key] : $Value.$key) -or $null -ne $Value.$Name))
        {
            return
        }
    }
    $others = @($names | Where-Object { $_ -notin $Known -and $_ -notin "id", "type" })
    if ($PSBoundParameters.ContainsKey('Known') -and $others.Count -eq 0)
    {
        return
    }
    $message = "The field '$Name' is missing."
    if ($others.Count -gt 0)
    {
        $message += " Given instead: $(($others | Sort-Object) -join ', ')."
    }
    throw [System.ArgumentException]::new("$message To send an empty value, set '$Name' to null.")
}
