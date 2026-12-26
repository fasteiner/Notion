function ConvertFrom-NotionJson
{
    <#
    .SYNOPSIS
        Reads JSON from Notion and leaves every text as it is.

    .DESCRIPTION
        ConvertFrom-Json turns each text that looks like a date into a local date and time: the time zone is lost, a day
        becomes a point in time, and a sentence that is only a time stamp is changed. PowerShell can switch that off since
        version 7.5 only.

        Names that differ in upper and lower case only cannot live in one PowerShell object: the first one stays, with a
        warning.

    .PARAMETER Json
        The JSON text as Notion sent it.

    .EXAMPLE
        ConvertFrom-NotionJson -Json '{"start":"2026-09-15T09:00:00.000+02:00"}'

        Returns an object with the text "2026-09-15T09:00:00.000+02:00".

    .OUTPUTS
        [pscustomobject]
    #>
    [CmdletBinding()]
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
            $value = $isObjectEnd ? [pscustomobject]$current : $current.ToArray()
            $current = $parents.Pop()
            $name = $names.Pop()
        }
        if ($current -is [System.Collections.Generic.List[object]])
        {
            $current.Add($value)
        }
        elseif ($current.Contains($name))
        {
            Write-Warning "'$name' is there twice in the answer of Notion, with other upper and lower case. Only the first one can be read."
        }
        else
        {
            $current[$name] = $value
        }
    }
    if ($parents.Count -or $result.Count -ne 1)
    {
        throw [System.FormatException]::new("The JSON text is not complete.")
    }
    return $result[0]
}
