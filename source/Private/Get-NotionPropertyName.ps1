function Get-NotionPropertyName
{
    <#
    .SYNOPSIS
        Returns the names of the Notion properties in an answer of the API.

    .DESCRIPTION
        The properties of a page or a database come as an object or as a dictionary whose names are chosen by the user.
        Every name is returned, also one that a dictionary uses itself, such as "Count" or "Keys".

    .PARAMETER InputObject
        The object or dictionary with the properties. Nothing is returned for $null and for an empty one.

    .EXAMPLE
        Get-NotionPropertyName -InputObject ([PSCustomObject]@{ Name = 1; Count = 2 })

        Returns "Name" and "Count".

    .OUTPUTS
        [string]
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true, Position = 0)]
        [AllowNull()]
        [object] $InputObject
    )

    if ($null -eq $InputObject)
    {
        return
    }
    if ($InputObject -is [System.Collections.IDictionary])
    {
        # $InputObject.Keys would be the entry "Keys", if there is one.
        foreach ($entry in $InputObject.GetEnumerator())
        {
            $entry.Key
        }
        return
    }
    foreach ($property in $InputObject.PSObject.Properties)
    {
        $property.Name
    }
}
