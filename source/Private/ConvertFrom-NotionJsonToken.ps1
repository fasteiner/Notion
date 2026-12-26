function ConvertFrom-NotionJsonToken
{
    <#
    .SYNOPSIS
        Turns one parsed JSON value, with everything in it, into PowerShell objects.

    .DESCRIPTION
        An object becomes a pscustomobject, a list an array and a single value the matching .NET value. Names that differ
        in upper and lower case only cannot live in one PowerShell object: the first one stays, with a warning.

    .PARAMETER Token
        The value as Newtonsoft.Json parsed it.

    .EXAMPLE
        ConvertFrom-NotionJsonToken -Token ([Newtonsoft.Json.Linq.JToken]::Parse('{"a":[1,2]}'))

        Returns an object with the property "a" and its two numbers.

    .OUTPUTS
        [pscustomobject]
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject], [object[]])]
    param (
        [Parameter(Mandatory = $true, HelpMessage = "The value as Newtonsoft.Json parsed it")]
        [AllowNull()]
        [object]$Token
    )

    if ($Token -is [Newtonsoft.Json.Linq.JObject])
    {
        $result = [pscustomobject]@{}
        foreach ($property in $Token.Properties())
        {
            if ($result.PSObject.Properties[$property.Name])
            {
                Write-Warning "'$($property.Name)' is there twice in the answer of Notion, with other upper and lower case. Only the first one can be read."
                continue
            }
            $value = ConvertFrom-NotionJsonToken -Token $property.Value
            $result.PSObject.Properties.Add([psnoteproperty]::new($property.Name, $value))
        }
        return $result
    }
    if ($Token -is [Newtonsoft.Json.Linq.JArray])
    {
        $list = [object[]]::new($Token.Count)
        for ($index = 0; $index -lt $list.Length; $index++)
        {
            $list[$index] = ConvertFrom-NotionJsonToken -Token $Token[$index]
        }
        return , $list
    }
    return $Token.Value
}
