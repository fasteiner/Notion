function ConvertTo-NotionTableRowData
{
    <#
    .SYNOPSIS
        Converts objects or hashtables into rows of cells, with their names as the first row.

    .DESCRIPTION
        Every name that occurs in one of the objects gets a column, a missing value an empty cell.
        The keys of a hashtable have no order and are sorted, all others keep their order.

    .PARAMETER InputObject
        The objects or hashtables.

    .EXAMPLE
        ConvertTo-NotionTableRowData -InputObject (Get-Process | Select-Object -Property Name, Id)
    #>
    [CmdletBinding()]
    [OutputType([object[]])]
    param (
        [Parameter(Mandatory)]
        [object[]]$InputObject
    )

    $names = [System.Collections.Generic.List[string]]::new()
    foreach ($item in $InputObject)
    {
        $own = switch ($item)
        {
            # get_Keys(), because Keys is the value if there is a column with this name
            { $_ -is [hashtable] } { $_.get_Keys() | Sort-Object; break }
            { $_ -is [System.Collections.IDictionary] } { $_.get_Keys(); break }
            default { $_.PSObject.Properties.Name }
        }
        foreach ($name in $own)
        {
            if ($name -notin $names)
            {
                $names.Add($name)
            }
        }
    }
    $rows = [System.Collections.Generic.List[object]]::new()
    $rows.Add($names.ToArray())
    foreach ($item in $InputObject)
    {
        $cells = [object[]]::new($names.Count)
        for ($column = 0; $column -lt $names.Count; $column++)
        {
            # Not $item.Count: PowerShell answers 1 for every object that has no such property
            $name = $names[$column]
            $cells[$column] = $item -is [System.Collections.IDictionary] ? $item[$name] : $item.PSObject.Properties[$name].Value
        }
        $rows.Add($cells)
    }
    return $rows.ToArray()
}
