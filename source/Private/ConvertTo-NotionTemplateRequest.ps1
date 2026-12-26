function ConvertTo-NotionTemplateRequest
{
    <#
    .SYNOPSIS
        Converts a template into the form the API expects in a request.

    .DESCRIPTION
        New-NotionPage and Update-NotionPage share this part of the request. A value that is not exactly one template
        throws, so that a search without a result does not create an empty page.

    .PARAMETER Value
        "default", the id of a template, or an object with an id, for example from Get-NotionTemplate.

    .PARAMETER TimeZone
        The time zone for @now and @today in the template.

    .EXAMPLE
        ConvertTo-NotionTemplateRequest -Value 'default' -TimeZone 'Europe/Vienna'

    .OUTPUTS
        [hashtable]
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true, HelpMessage = "The template")]
        [AllowNull()]
        [AllowEmptyString()]
        [AllowEmptyCollection()]
        [object]$Value,

        [Parameter(HelpMessage = "The time zone for the template")]
        [string]$TimeZone
    )

    $templates = @($Value)
    $template = $templates.Count -eq 1 ? $templates[0] : $null
    if ($template -is [string] -and $template -eq 'default')
    {
        $request = @{ type = 'default' }
    }
    else
    {
        $id = [string]($template -is [string] -or $template -is [guid] ? $template : $template.id)
        if ($id -notmatch '^[0-9a-f]{8}-?([0-9a-f]{4}-?){3}[0-9a-f]{12}$')
        {
            throw [System.ArgumentException]::new("The template has to be 'default', one template or its id. Get-NotionTemplate finds a template by its name.")
        }
        $request = @{ type = 'template_id'; template_id = $id }
    }
    if ($TimeZone)
    {
        $request.timezone = $TimeZone
    }
    return $request
}
