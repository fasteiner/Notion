function Get-NotionUser
{
    <#
    .SYNOPSIS
        Retrieves information about a specific Notion user.

    .DESCRIPTION
        The `Get-NotionUser` function retrieves details about a specific user from Notion by making a GET request
        to the Notion API's `/v1/users/{user_id}` endpoint, utilizing the `Invoke-NotionApiCall` function.

    .PARAMETER UserId
        The unique identifier of the Notion user. Possible values: '`$null' (list all users) or 'me' (the API User) or a user ID.

    .EXAMPLE
        Get-NotionUser -UserId "d5f1d1a5-7b16-4c2a-a2a6-7d43574a1787"

        Reads the user with this ID.

    .EXAMPLE
        Get-NotionUser

        Reads all users of the workspace.

    .OUTPUTS
        [notion_user]
        People are returned as notion_people_user, bots as notion_bot_user.

    .NOTES
        - Ensure that the Notion API integration has the necessary permissions to access user information.
        - The API token and version are handled within the `Invoke-NotionApiCall` function.

    .LINK
        https://developers.notion.com/reference/get-user
    #>
    [CmdletBinding()]
    [OutputType([notion_user])]
    param (
        [Parameter(Mandatory = $false, HelpMessage = "Possible values: '`$null' or 'me' or a user ID.")]
        [Alias("Id")]
        [ValidatePattern("^(me|[a-f0-9]{8}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{4}-[a-f0-9]{12})?$")]
        [string]$UserId
    )

    # Construct the API endpoint URL
    $url = "/users/$UserId"

    try
    {
        # Make the API call using the Invoke-NotionApiCall function
        $response = Invoke-NotionApiCall -uri $url -method "GET"

        # Return the response to the caller
        return $response.foreach({[notion_user]::ConvertFromObject($_)})
    }
    catch
    {
        # Handle any errors that occur during the API call
        Write-Error "Failed to retrieve the user information: $_"
    }
}
