function Get-NotionDatabase
{
    <#
    .SYNOPSIS
        Reads the structure of a Notion database.

    .DESCRIPTION
        The Get-NotionDatabase function reads a database: its title, description, properties (columns), parent,
        icon and cover. It does not read the entries of the database.

    .PARAMETER DatabaseId
        The ID of the database to read. IDs and databases can be piped in.

    .INPUTS
        [string], [notion_database]

    .OUTPUTS
        [notion_database]
        The database. Nothing if the request failed.

    .EXAMPLE
        Get-NotionDatabase -DatabaseId "668d797c-76fa-4934-9b05-ad288df2d136"

        Reads the database with this ID.

    .LINK
        https://developers.notion.com/reference/retrieve-a-database
    #>
    [CmdletBinding()]
    [OutputType([notion_database])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the database to read")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$DatabaseId
    )

    process
    {
        $response = Invoke-NotionApiCall -method GET -uri "/databases/$DatabaseId"
        if ($null -ne $response)
        {
            [notion_database]::ConvertFromObject($response) | Register-NotionReadRelation
        }
    }
}
