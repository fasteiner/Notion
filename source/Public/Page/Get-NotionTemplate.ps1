function Get-NotionTemplate
{
    <#
    .SYNOPSIS
        Lists the templates of a data source or a database.

    .DESCRIPTION
        The Get-NotionTemplate function returns the page templates of a data source, with their id and name.
        New-NotionPage and Update-NotionPage take one of them as -Template. Templates are made in the Notion app.

    .PARAMETER DataSourceId
        The id of the data source. Ids and data sources can be piped in.

    .PARAMETER DatabaseId
        The id of a database with one data source. Databases can be piped in.

    .PARAMETER Name
        Returns only templates whose name contains this text. Upper and lower case are the same.

    .INPUTS
        [string], [notion_data_source], [notion_database]

    .OUTPUTS
        [notion_template]

    .EXAMPLE
        Get-NotionTemplate -DatabaseId "668d797c-76fa-4934-9b05-ad288df2d136"

        Lists the templates of the database.

    .EXAMPLE
        $template = Get-NotionTemplate -DatabaseId $databaseId -Name "Bug report"
        New-NotionPage -Parent (Get-NotionDatabase -DatabaseId $databaseId) -Title "Login fails" -Template $template

        Creates an entry from the template "Bug report".

    .LINK
        https://developers.notion.com/reference/list-data-source-templates
    #>
    [CmdletBinding(DefaultParameterSetName = 'DataSource')]
    [OutputType([notion_template])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ParameterSetName = 'DataSource', ValueFromPipeline = $true, HelpMessage = "The id of the data source")]
        [ValidateNotNullOrEmpty()]
        [string]$DataSourceId,

        [Parameter(Mandatory = $true, ParameterSetName = 'Database', ValueFromPipelineByPropertyName = $true, HelpMessage = "The id of the database")]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$DatabaseId,

        [Parameter(HelpMessage = "A part of the name of the template")]
        [ValidateNotNullOrEmpty()]
        [string]$Name
    )

    process
    {
        # A data source from the pipeline has an id like a database
        $sourceId = if ($MyInvocation.ExpectingInput -and $_ -is [notion_data_source])
        {
            $_.id
        }
        elseif ($DatabaseId)
        {
            Resolve-NotionDataSource -DatabaseId $DatabaseId -Cmdlet $PSCmdlet
        }
        else
        {
            $DataSourceId
        }
        if (-not $sourceId)
        {
            return   # Resolve-NotionDataSource already wrote the error
        }
        $query = $Name ? @{ name = $Name } : @{}
        foreach ($template in Invoke-NotionApiCall -Uri "/data_sources/$sourceId/templates" -Method GET -QueryParameter $query -ItemField templates -APIVersion $script:NotionDataSourceVersion)
        {
            [notion_template]::ConvertFromObject($template)
        }
    }
}
