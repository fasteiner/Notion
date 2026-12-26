function Write-NotionIgnoredFieldWarning
{
    <#
    .SYNOPSIS
        Warns about fields of an input that the object made from it does not have.

    .DESCRIPTION
        A misspelled field next to a right one, such as "finish" in @{ start = '2026-01-01'; finish = '2026-02-01' },
        would be lost without a message. Looks into the fields and lists of both, too.
        What has an id comes from Notion, which can have fields the module does not know yet: no warning.

    .PARAMETER Value
        What was given: tables or objects. Everything else is ignored.

    .PARAMETER Result
        The object of the module that was made from it.

    .PARAMETER Name
        The name of the field both are from.

    .EXAMPLE
        Write-NotionIgnoredFieldWarning -Value $Value.date -Result $property.date -Name 'date'
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowNull()]
        [object]$Value,

        [Parameter(Mandatory = $true)]
        [AllowNull()]
        [object]$Result,

        [Parameter(Mandatory = $true)]
        [string]$Name
    )

    if ($Value -is [array] -and $Result -is [array])
    {
        # A long text becomes several: then nobody can say which belong together
        for ($index = 0; $index -lt $Value.Count -and $Value.Count -eq $Result.Count; $index++)
        {
            Write-NotionIgnoredFieldWarning -Value $Value[$index] -Result $Result[$index] -Name $Name
        }
        return
    }
    $isDictionary = $Value -is [System.Collections.IDictionary]
    # -is [PSCustomObject] is also true for other objects
    $isInput = $isDictionary -or ($null -ne $Value -and $Value.GetType() -eq [System.Management.Automation.PSCustomObject])
    # A block has already been checked
    if (-not $isInput -or $Value.id -or $null -eq $Result -or $Result -is [notion_block] -or $Result.GetType().Assembly -ne [notion_block].Assembly)
    {
        return
    }
    $known = $Result.PSObject.Properties.Name
    $names = $isDictionary ? @($Value.get_Keys()) : @($Value.PSObject.Properties.Name)
    foreach ($field in $names.Where({ $null -ne $Value.$_ }))
    {
        if ($field -in $known)
        {
            Write-NotionIgnoredFieldWarning -Value $Value.$field -Result $Result.$field -Name "$Name.$field"
        }
        elseif ($field -in 'object', 'type' -or ($Value.$field -is [array] -and $Value.$field.Count -eq 0) -or
            ($field -eq 'data_source_id' -and $Value.database_id))
        {
            # Nothing is lost: an empty list, and the second ID that Notion returns for the target of a relation
            continue
        }
        else
        {
            Write-Warning "The field '$Name.$field' is not known and was ignored. Known are: $(($known | Sort-Object) -join ', ')."
        }
    }
}
