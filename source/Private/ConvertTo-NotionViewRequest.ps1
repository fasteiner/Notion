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

    if ($Type -eq 'dashboard' -and @('Filter', 'Sort', 'QuickFilter', 'Configuration').Where({ $Parameter.ContainsKey($_) }))
    {
        throw [System.ArgumentException]::new('A dashboard has no filter, sorts, quick filters or configuration of its own. Notion would drop them or refuse the view.')
    }

    # A copy of a hashtable, or of an object as Get-NotionView returns it. The names are case-sensitive in Notion.
    $toTable = {
        param ($Value, $What)

        $table = [System.Collections.Specialized.OrderedDictionary]::new([System.StringComparer]::Ordinal)
        if ($Value -is [System.Collections.IDictionary])
        {
            foreach ($entry in $Value.GetEnumerator()) { $table[[string]$entry.Key] = $entry.Value }
        }
        elseif ($Value.PSObject.BaseObject -is [System.Management.Automation.PSCustomObject])
        {
            foreach ($property in $Value.PSObject.Properties) { $table[$property.Name] = $property.Value }
        }
        else
        {
            throw [System.ArgumentException]::new("The $What must be a hashtable, or an object as Get-NotionView returns it.")
        }
        return $table
    }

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
            $request.quick_filters = & $toTable $Parameter.QuickFilter 'quick filters'
            if ($request.quick_filters.get_Count() -eq 0)
            {
                throw [System.ArgumentException]::new('There is no quick filter in the hashtable. To remove all quick filters of a view, give $null instead.')
            }
            foreach ($entry in @($request.quick_filters.GetEnumerator()))
            {
                $condition = $entry.Value
                if ($condition -is [notion_property_filter])
                {
                    if ($condition.timestamp)
                    {
                        throw [System.ArgumentException]::new("The quick filter '$($entry.Key)' is for a timestamp. A quick filter needs a property.")
                    }
                    # The key names the property here
                    $condition = $condition.ToRequest()
                    $condition.Remove('property')
                }
                elseif ($null -ne $condition -and $condition -isnot [System.Collections.IDictionary] -and $condition.PSObject.BaseObject -isnot [System.Management.Automation.PSCustomObject])
                {
                    throw [System.ArgumentException]::new("The quick filter '$($entry.Key)' must be made with New-NotionFilter, be a condition such as @{ select = @{ equals = 'A' } }, or be @{} for one without a condition.")
                }
                $request.quick_filters[$entry.Key] = $condition
            }
        }
    }
    if ($Parameter.ContainsKey('Configuration'))
    {
        $request.configuration = & $toTable $Parameter.Configuration 'configuration'
        if ($request.configuration.get_Count() -eq 0)
        {
            throw [System.ArgumentException]::new('The configuration is empty.')
        }
        if ($Type -and -not $request.configuration['type'])
        {
            $request.configuration['type'] = $Type
        }
        if ($Type -and $request.configuration['type'] -ne $Type)
        {
            throw [System.ArgumentException]::new("The configuration is for a view of the type $($request.configuration['type']), but the view has the type $Type.")
        }
    }
    return $request
}
