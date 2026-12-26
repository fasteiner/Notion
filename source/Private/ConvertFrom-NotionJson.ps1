function ConvertFrom-NotionJson
{
    <#
    .SYNOPSIS
        Reads JSON from Notion and leaves every text as it is.

    .DESCRIPTION
        ConvertFrom-Json turns each text that looks like a date into a local date and time: the time zone is lost, a day
        becomes a point in time, and a sentence that is only a time stamp is changed. PowerShell can switch that off since
        version 7.5 only.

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
    try
    {
        return ConvertFrom-NotionJsonToken -Token ([Newtonsoft.Json.Linq.JToken]::Load($reader))
    }
    finally
    {
        $reader.Close()
    }
}
