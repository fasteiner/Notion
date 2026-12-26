function Connect-Notion
{
    <#
    .SYNOPSIS
    Connects to the Notion API using the provided Bearer token and URL.

    .DESCRIPTION
    The Connect-Notion function is used to establish a connection to the Notion API. It requires a Bearer token and the URL to the Notion API. Optionally, you can specify the API version.

    How to obtain an Bearer Token / Notion API Key / Integration Key?
    1. Register a new account at [https://notion.com](https://notion.com)
    2. [https://developers.notion.com](https://developers.notion.com) -> Click "View my integrations"
    3. At "My integrations" click Add (**+**)
    4. Select the name, workspace, type and logo - Click "Save"
    5. Click on "Configure"
    6. Secret -> Click on "Show"
    7. Click on "Copy"
    8. That's your Bearer Token / API Key / Integration Token

    .PARAMETER BearerToken
    The Bearer token (aka APIKey) used for authentication. This parameter is mandatory.

    .PARAMETER ApiUrl
    The URL to the Notion API. This parameter is optional and defaults to 'https://api.notion.com/v1'

    .PARAMETER APIVersion
    The version of the Notion API to use. Valid values are '2022-02-22' and '2022-06-28'. This parameter is optional and defaults to '2022-06-28'.

    .EXAMPLE
    $BearerToken = Read-Host -Prompt "Enter your Bearer token" -AsSecureString
    Connect-Notion -BearerToken $BearerToken

    Asks for the API token and connects to the Notion API.

    .EXAMPLE
    $BearerToken = Get-Secret -Name Notion
    Connect-Notion -BearerToken $BearerToken -APIVersion "2022-06-28"

    Takes the token from a vault of the module SecretManagement and names the API version.

    .OUTPUTS
    System.Collections.Hashtable
    Returns a hashtable containing the URL and API version used for the connection.

    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true, HelpMessage = "The Bearer token used for authentication as secure string")]
        [Alias("bearer")]
        [securestring]$BearerToken,
        [Parameter(Mandatory = $false, HelpMessage = "The URL to Notion e.g. https://api.notion.com/v1")]
        [Alias("notionURL")]
        [ValidateNotNullOrEmpty()]
        [string]$ApiUrl = "https://api.notion.com/v1",
        [ValidateSet('2022-02-22', '2022-06-28')]
        [Parameter(Mandatory = $false, HelpMessage = "The API version '2022-02-22' or '2022-06-28'")]
        [string]$APIVersion = '2022-06-28'
    )

    $ApiUrl = $ApiUrl.TrimEnd("/")
    try
    {
        $null = Invoke-NotionApiCall "$ApiUrl/users/me" -APIKey $BearerToken -APIVersion $APIVersion -ErrorAction Stop
    }
    catch
    {
        $record = [System.Management.Automation.ErrorRecord]::new(
            [System.InvalidOperationException]::new("Failed to connect to Notion API. $($_.Exception.Message)"),
            "NotionConnectionFailed",
            $_.CategoryInfo.Category,
            $ApiUrl
        )
        $record.ErrorDetails = [System.Management.Automation.ErrorDetails]::new($record.Exception.Message)
        $record.ErrorDetails.RecommendedAction = "Please check your Bearer token and URL."
        $PSCmdlet.WriteError($record)
        return
    }
    $script:NotionAPIKey = $BearerToken
    $script:NotionApiUri = $ApiUrl
    $script:NotionAPIVersion = $APIVersion
    Write-Verbose "Successfully connected to the Notion API."

    return @{
        url     = $script:NotionApiUri
        version = $script:NotionAPIVersion
    }
}
