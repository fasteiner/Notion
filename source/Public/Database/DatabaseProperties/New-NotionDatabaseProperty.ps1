function New-NotionDatabaseProperty
{
    <#
    .SYNOPSIS
        Makes a database property of any type.

    .DESCRIPTION
        The New-NotionDatabaseProperty function makes the definition of a property (column) of the given type.
        It calls the command of that type, for example New-NotionSelectDatabaseProperty for "select", and passes
        the other parameters on. A parameter that the type does not know is an error.
        Nothing is sent to Notion.

    .PARAMETER Type
        The type of the property, for example checkbox, number, select or relation.

    .PARAMETER PropertyDescription
        The description of the property itself, for every type. Notion shows it at the column.
        An empty text removes the description of an existing property, $null is the same as not given.

    .PARAMETER Name
        select, multi_select, status: the options: names, or objects with name, color,
        description, group and id.

    .PARAMETER Color
        select, multi_select, status: the color of the options.

    .PARAMETER Id
        select, multi_select, status: the ID of an option that already exists.

    .PARAMETER Description
        select, multi_select, status: the description of the options.

    .PARAMETER Group
        status: the group of the options, To-do, In progress or Complete.

    .PARAMETER Expression
        formula: the formula as it is written in Notion.

    .PARAMETER Format
        number: the format of the number, for example euro.

    .PARAMETER DatabaseId
        relation: the ID of the other database.

    .PARAMETER DataSourceId
        relation: the ID of the other data source, instead of the database.

    .PARAMETER RelationType
        relation: single_property (default) or dual_property.

    .PARAMETER SyncedPropertyId
        relation: the ID of the matching property in the other database.

    .PARAMETER SyncedPropertyName
        relation: the name of the matching property in the other database.

    .PARAMETER RelationPropertyName
        rollup: the name of the relation property in the same database.

    .PARAMETER RollupPropertyName
        rollup: the name of the property that is summarized.

    .PARAMETER Function
        rollup: how the values are summarized, for example sum.

    .PARAMETER Prefix
        unique_id: the text in front of the number.

    .OUTPUTS
        [DatabasePropertiesBase]
        The property, an object of the class that belongs to the type.

    .EXAMPLE
        New-NotionDatabaseProperty -Type select -Name "Low", "High"

        Makes a select property with two options.

    .EXAMPLE
        New-NotionDatabaseProperty -Type status -Name "Review", "Test" -Group "In progress"

        Makes a status property with two options in the group "In progress".

    .EXAMPLE
        New-NotionDatabase -Parent (Get-NotionPage -PageId $pageId) -Title "Shopping" -Properties @{
            Name  = New-NotionDatabaseProperty -Type title
            Price = New-NotionDatabaseProperty -Type number -Format euro -PropertyDescription "Net price"
        }

        Creates a database with two properties, one of them with a description.

    .LINK
        https://developers.notion.com/reference/property-object
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSReviewUnusedParameter', '', Justification = 'Passed on with PSBoundParameters.')]
    [CmdletBinding()]
    [OutputType([DatabasePropertiesBase])]
    param (
        [Parameter(Mandatory = $true, Position = 0)]
        [ValidateSet('checkbox', 'created_by', 'created_time', 'date', 'email', 'files', 'formula', 'last_edited_by', 'last_edited_time', 'multi_select', 'number', 'people', 'phone_number', 'place', 'relation', 'rich_text', 'rollup', 'select', 'status', 'title', 'unique_id', 'url')]
        [string]$Type,

        [Parameter()]
        [AllowNull()]
        [object]$PropertyDescription,

        [Parameter()]
        [object[]]$Name,

        [Parameter()]
        [ValidateSet('default', 'gray', 'brown', 'orange', 'yellow', 'green', 'blue', 'purple', 'pink', 'red')]
        [string]$Color,

        [Parameter()]
        [string]$Id,

        [Parameter()]
        [AllowNull()]
        [object]$Description,

        [Parameter()]
        [ValidateSet('To-do', 'In progress', 'Complete')]
        [string]$Group,

        [Parameter()]
        [string]$Expression,

        [Parameter()]
        [notion_database_property_format_type]$Format,

        [Parameter()]
        [string]$DatabaseId,

        [Parameter()]
        [string]$DataSourceId,

        [Parameter()]
        [notion_database_relation_type]$RelationType,

        [Parameter()]
        [string]$SyncedPropertyId,

        [Parameter()]
        [string]$SyncedPropertyName,

        [Parameter()]
        [string]$RelationPropertyName,

        [Parameter()]
        [string]$RollupPropertyName,

        [Parameter()]
        [notion_rollup_function_type]$Function,

        [Parameter()]
        [string]$Prefix
    )

    # multi_select: New-NotionMultiSelectDatabaseProperty
    $noun = -join ($Type.Split('_').ForEach({ $_.Substring(0, 1).ToUpperInvariant() + $_.Substring(1) }))
    $command = Get-Command -Name "New-Notion$($noun)DatabaseProperty" -CommandType Function
    $null = $PSBoundParameters.Remove('Type')
    $null = $PSBoundParameters.Remove('PropertyDescription')
    foreach ($parameter in $PSBoundParameters.Keys)
    {
        if (-not $command.Parameters.ContainsKey($parameter))
        {
            # Not ThrowTerminatingError: within if, $( ) or a function that would end only the innermost statement, and the
            # value would be $null, which removes or clears something in Notion. Without the preference, -ErrorAction
            # SilentlyContinue would ignore the throw.
            $ErrorActionPreference = 'Stop'
            throw [System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("A property of the type '$Type' has no parameter -$parameter."),
                    "ParameterDoesNotFitType,$($MyInvocation.MyCommand.Name)", [System.Management.Automation.ErrorCategory]::InvalidArgument, $parameter)
        }
    }
    # Without this, PowerShell would ask for the value and a script would wait forever.
    # One parameter set has to be complete: a relation needs a database or a data source.
    $missing = [System.Collections.Generic.List[string]]::new()
    foreach ($set in $command.ParameterSets)
    {
        $needed = $set.Parameters.Where({ $_.IsMandatory -and -not $PSBoundParameters.ContainsKey($_.Name) }).Name
        if (-not $needed)
        {
            $missing.Clear()
            break
        }
        $missing.Add("-$($needed -join ' and -')")
    }
    if ($missing.Count -gt 0)
    {
        $ErrorActionPreference = 'Stop'
        throw [System.Management.Automation.ErrorRecord]::new(
                [System.ArgumentException]::new("A property of the type '$Type' needs $($missing -join ' or ')."),
                "ParameterMissing,$($MyInvocation.MyCommand.Name)", [System.Management.Automation.ErrorCategory]::InvalidArgument, $Type)
    }
    try
    {
        $property = & $command @PSBoundParameters
    }
    catch
    {
        # Ends the statement of the caller, too. Else @{ Total = New-NotionDatabaseProperty ... } would go on with $null,
        # and Update-NotionDatabase removes a property that is $null.
        $ErrorActionPreference = 'Stop'
        throw $_
    }
    if ($null -ne $PropertyDescription)
    {
        $property.description = "$PropertyDescription"
    }
    return $property
}
