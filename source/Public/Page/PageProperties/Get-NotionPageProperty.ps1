function Get-NotionPageProperty
{
    <#
    .SYNOPSIS
        Retrieves one property of a Notion page, complete.

    .DESCRIPTION
        Retrieves the value of one property of a page. Get-NotionPage returns at most 25 pages of a relation and may
        leave out people and mentions. This command returns all of them, as one property.

    .PARAMETER PageId
        The ID of the page. A page from Get-NotionPage can be piped in.

    .PARAMETER PropertyId
        The ID of the property as Notion returns it, such as "f%5C%3Ap", or its name. The title always has the ID "title".

    .EXAMPLE
        Get-NotionPageProperty -PageId "b55c9c91-384d-452b-81db-d1ef79372b75" -PropertyId "title"

        Returns the title of the page.

    .EXAMPLE
        $page = Get-NotionPage -PageId "b55c9c91-384d-452b-81db-d1ef79372b75"
        $page | Get-NotionPageProperty -PropertyId $page.properties["Name"].id

        Returns the property "Name" of the page.

    .OUTPUTS
        The class of the property, such as notion_relation_page_property.

    .LINK
        https://developers.notion.com/reference/retrieve-a-page-property
    #>
    [CmdletBinding()]
    [OutputType([PagePropertiesBase])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the page")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$PageId,

        [Parameter(Mandatory = $true, Position = 1, HelpMessage = "The ID of the property")]
        [ValidateNotNullOrEmpty()]
        [string]$PropertyId
    )

    process
    {
        # The whole answer: the result of a rollup and the type of an empty property are next to the results.
        # A name can have characters that end the path. An ID is encoded already: %XX stays as it is.
        $property = [regex]::Replace($PropertyId, '[?#/\\]|%(?![0-9A-Fa-f]{2})', { [uri]::EscapeDataString($args[0].Value) })
        $response = Invoke-NotionApiCall -Uri "/pages/$PageId/properties/$property" -Method GET -Raw
        if ($null -eq $response)
        {
            return
        }
        $result = [PagePropertiesBase]::ConvertFromPropertyItem($response)
        if ($result.type -eq "rollup" -and $result.rollup.type -eq "unsupported")
        {
            Write-Warning "Notion does not calculate the rollup '$PropertyId' ($($result.rollup.function)). The values of the related pages are in rollup.array."
        }
        $result
    }
}
