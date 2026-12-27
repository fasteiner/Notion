function Copy-NotionRequestBody
{
    <#
    .SYNOPSIS
        Copies the first level of a request body.

    .DESCRIPTION
        Invoke-NotionApiCall adds the paging parameters to the copy, so the body of the caller never changes.

    .PARAMETER Body
        A hashtable, an object or $null.

    .EXAMPLE
        Copy-NotionRequestBody -Body @{ query = "Roadmap" }

        Returns an ordered dictionary with the same entries.

    .OUTPUTS
        [System.Collections.Specialized.OrderedDictionary]
    #>
    [CmdletBinding()]
    [OutputType([System.Collections.Specialized.OrderedDictionary])]
    param (
        [Parameter(HelpMessage = "A hashtable or an object")]
        [object]$Body
    )

    $copy = [ordered]@{}
    if ($Body -is [System.Collections.IDictionary])
    {
        foreach ($key in $Body.Keys)
        {
            $copy[$key] = $Body[$key]
        }
    }
    elseif ($null -ne $Body)
    {
        foreach ($property in $Body.PSObject.Properties)
        {
            $copy[$property.Name] = $property.Value
        }
    }
    return $copy
}
