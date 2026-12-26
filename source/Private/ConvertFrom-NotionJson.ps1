function ConvertFrom-NotionJson
{
    <#
    .SYNOPSIS
        Reads JSON from Notion and leaves every text as it is.

    .DESCRIPTION
        ConvertFrom-Json turns each text that looks like a date into a local date and time: the time zone is lost, a day
        becomes a point in time, and a sentence that is only a time stamp is changed. PowerShell can switch that off since
        version 7.5 only.

        One PowerShell object cannot hold two names that differ in upper and lower case only, or an empty name. Notion allows
        both for properties. Such an object is returned as a hashtable that tells upper and lower case apart.

    .PARAMETER Json
        The JSON text as Notion sent it.

    .EXAMPLE
        ConvertFrom-NotionJson -Json '{"start":"2026-09-15T09:00:00.000+02:00"}'

        Returns an object with the text "2026-09-15T09:00:00.000+02:00".

    .OUTPUTS
        [pscustomobject]
    #>
    [CmdletBinding()]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSUseLiteralInitializerForHashtable", "", Justification = "@{} does not tell upper and lower case apart")]
    [OutputType([pscustomobject])]
    param (
        [Parameter(Mandatory = $true, HelpMessage = "The JSON text")]
        [string]$Json
    )

    $reader = [Newtonsoft.Json.JsonTextReader]::new([System.IO.StringReader]::new($Json))
    $reader.DateParseHandling = [Newtonsoft.Json.DateParseHandling]::None
    $reader.MaxDepth = 1024

    # One loop instead of a call for each value: an answer has tens of thousands of them.
    # $current is what is being filled: a dictionary for an object, a list for an array and for the result.
    $parents = [System.Collections.Generic.Stack[object]]::new()
    $names = [System.Collections.Generic.Stack[string]]::new()
    $result = [System.Collections.Generic.List[object]]::new()
    $current = $result
    $name = $null
    while ($reader.Read())
    {
        $token = $reader.TokenType
        if ($token -eq [Newtonsoft.Json.JsonToken]::PropertyName)
        {
            $name = $reader.Value
            continue
        }
        $isObjectStart = $token -eq [Newtonsoft.Json.JsonToken]::StartObject
        if ($isObjectStart -or $token -eq [Newtonsoft.Json.JsonToken]::StartArray)
        {
            $parents.Push($current)
            $names.Push($name)
            $current = $isObjectStart ? [ordered]@{} : [System.Collections.Generic.List[object]]::new()
            continue
        }

        $value = $reader.Value
        $isObjectEnd = $token -eq [Newtonsoft.Json.JsonToken]::EndObject
        if ($isObjectEnd -or $token -eq [Newtonsoft.Json.JsonToken]::EndArray)
        {
            $value = $isObjectEnd ? ($current -is [hashtable] ? $current : [pscustomobject]$current) : $current.ToArray()
            $current = $parents.Pop()
            $name = $names.Pop()
        }
        if ($current -is [System.Collections.Generic.List[object]])
        {
            $current.Add($value)
        }
        else
        {
            if ($current -isnot [hashtable] -and (-not $name -or $current.Contains($name)))
            {
                # Unlike @{}, this one tells upper and lower case apart.
                $known = $current
                $current = [hashtable]::new([System.StringComparer]::Ordinal)
                foreach ($entry in $known.GetEnumerator())
                {
                    $current[$entry.Key] = $entry.Value
                }
            }
            $current[$name] = $value
        }
    }
    if ($parents.Count -or $result.Count -ne 1)
    {
        throw [System.FormatException]::new("The JSON text is not complete.")
    }
    return $result[0]
}
