function ConvertTo-NotionViewRequest
{
    <#
    .SYNOPSIS
        Builds the part of a request that describes how a view shows its entries.

    .DESCRIPTION
        The common part of New-NotionView and Update-NotionView: filter, sorts, quick filters and configuration.
        Only what was given is in the result, and $null stays $null, which clears a field. Throws for a value
        that Notion would drop without a word, or that would clear something by mistake.

    .PARAMETER Parameter
        The bound parameters of the calling command. Filter, Sort, QuickFilter and Configuration are used.

    .PARAMETER Type
        The type of the view, if it is known. The configuration needs it.

    .EXAMPLE
        $body = ConvertTo-NotionViewRequest -Parameter $PSBoundParameters -Type 'table'

    .OUTPUTS
        [hashtable]
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true, HelpMessage = "The bound parameters of the calling command")]
        [System.Collections.IDictionary]$Parameter,

        [Parameter(HelpMessage = "The type of the view, if it is known")]
        [string]$Type
    )

    $request = @{}
    if ($Parameter.ContainsKey('Filter'))
    {
        $request.filter = $null
        if ($null -ne $Parameter.Filter)
        {
            $request.filter = [notion_filter]::ConvertFromObject($Parameter.Filter).ToRequest()
            $isEmpty = $request.filter -is [System.Collections.IDictionary] ? $request.filter.Count -eq 0 : -not @($request.filter.PSObject.Properties)
            if ($isEmpty)
            {
                throw [System.ArgumentException]::new('The filter is empty.')
            }
        }
    }
    if ($Parameter.ContainsKey('Sort'))
    {
        $request.sorts = $null
        if ($null -ne $Parameter.Sort)
        {
            $request.sorts = @(foreach ($value in $Parameter.Sort)
                {
                    $sort = [notion_sort]::ConvertFromObject($value)
                    if ($sort.timestamp)
                    {
                        throw [System.ArgumentException]::new("A view cannot be sorted by the timestamp $($sort.timestamp), Notion would drop it. Sort by a property of the type $($sort.timestamp).")
                    }
                    if (-not $sort.property)
                    {
                        throw [System.ArgumentException]::new('A sort needs the name of a property.')
                    }
                    $sort.ToRequest()
                })
            if ($request.sorts.Count -eq 0)
            {
                throw [System.ArgumentException]::new('The list of sorts is empty.')
            }
        }
    }
    if ($Parameter.ContainsKey('QuickFilter'))
    {
        $request.quick_filters = $null
        if ($null -ne $Parameter.QuickFilter)
        {
            $request.quick_filters = @{}
            foreach ($name in $Parameter.QuickFilter.Keys)
            {
                $condition = $Parameter.QuickFilter[$name]
                if ($condition -is [notion_property_filter])
                {
                    # The key names the property here
                    $condition = $condition.ToRequest()
                    $condition.Remove('property')
                }
                if ($null -ne $condition -and $condition -isnot [System.Collections.IDictionary] -and $condition.PSObject.BaseObject -isnot [System.Management.Automation.PSCustomObject])
                {
                    throw [System.ArgumentException]::new("The quick filter '$name' must be made with New-NotionFilter, be a condition such as @{ select = @{ equals = 'A' } }, or be @{} for one without a condition.")
                }
                $request.quick_filters[$name] = $condition
            }
        }
    }
    if ($Parameter.ContainsKey('Configuration'))
    {
        # A copy: the hashtable belongs to the caller
        $request.configuration = @{}
        foreach ($name in $Parameter.Configuration.Keys)
        {
            $request.configuration[$name] = $Parameter.Configuration[$name]
        }
        if ($Type -and -not $request.configuration.type)
        {
            $request.configuration.type = $Type
        }
        if ($Type -and $request.configuration.type -ne $Type)
        {
            throw [System.ArgumentException]::new("The configuration is for a view of the type $($request.configuration.type), but the view has the type $Type.")
        }
    }
    return $request
}
