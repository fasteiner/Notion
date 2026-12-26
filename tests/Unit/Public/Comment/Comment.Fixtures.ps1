<#
    Shared setup for the unit tests of the comment commands (dot-sourced in BeforeAll).

    The comment commands call Invoke-NotionApiCall with -QueryParameter, -First and -PageSize.
    A Pester mock takes the parameters of the command it replaces. Where the built module still
    has an Invoke-NotionApiCall without -QueryParameter, a stand-in with these parameters is put
    in the module scope first, so the mock accepts them. With the current Invoke-NotionApiCall
    this does nothing.
#>

$module = Get-Module -Name $global:moduleName
if (-not (& $module { (Get-Command -Name Invoke-NotionApiCall).Parameters.ContainsKey('QueryParameter') }))
{
    & $module {
        function script:Invoke-NotionApiCall
        {
            [CmdletBinding()]
            param (
                [Parameter(Position = 0)][string]$Uri,
                [securestring]$APIKey,
                [string]$APIVersion,
                [string]$Method = 'GET',
                [object]$Body,
                [System.Collections.IDictionary]$QueryParameter = @{},
                [string]$FileName,
                [int]$PageSize,
                [int]$First,
                [switch]$Raw
            )
            throw 'Stand-in for the unit tests: mock Invoke-NotionApiCall.'
        }
    }
}

# A comment as the Notion API returns it (https://developers.notion.com/reference/comment-object)
function New-TestCommentResponse
{
    param (
        [string]$Id = 'c0000000-0000-4000-8000-000000000001',
        [string]$Text = 'Hello',
        [string]$ParentType = 'page_id',
        [string]$ParentId = 'p0000000-0000-4000-8000-000000000001'
    )
    [PSCustomObject]@{
        object           = 'comment'
        id               = $Id
        parent           = [PSCustomObject]@{ type = $ParentType; $ParentType = $ParentId }
        discussion_id    = 'd0000000-0000-4000-8000-000000000001'
        created_time     = '2025-01-02T03:04:00.000Z'
        last_edited_time = '2025-01-02T03:04:00.000Z'
        created_by       = [PSCustomObject]@{ object = 'user'; id = 'u0000000-0000-4000-8000-000000000001' }
        rich_text        = @([PSCustomObject]@{ type = 'text'; text = [PSCustomObject]@{ content = $Text; link = $null }; plain_text = $Text; href = $null })
    }
}

# An error as Invoke-NotionApiCall writes it for a refused request. A mock body runs in the scope
# of the test, so pass on the -ErrorAction of the call:
#   Write-Error -ErrorRecord (New-TestNotionError ...) -ErrorAction ($PesterBoundParameters.ErrorAction ?? "Continue")
function New-TestNotionError
{
    param ([int]$Status, [string]$Code, [string]$Message = 'Notion explains it.')
    $category = switch ($Status) { 403 { 'PermissionDenied' } 404 { 'ObjectNotFound' } default { 'InvalidOperation' } }
    $record = [System.Management.Automation.ErrorRecord]::new(
        [System.Exception]::new("HTTP error ${Status}: $Code - $Message"), "Notion.$Code", $category, $null)
    return $record
}
