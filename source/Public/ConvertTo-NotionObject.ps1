function ConvertTo-NotionObject
{
    <#
    .SYNOPSIS
        Converts an answer of the Notion API to the classes of this module.

    .DESCRIPTION
        ConvertTo-NotionObject reads the field "object" of the input and returns the matching class,
        for example notion_page, notion_database, notion_block, notion_comment or notion_user.
        A list is resolved, every entry of it is converted and returned on its own.

        An answer of Notion that has no class in this module, or that cannot be read, is returned as
        notion_unsupported_object. Its property "original_type" holds the name of the type, "raw" the
        original data. A value that does not come from Notion (it has no id) is refused with an error,
        and so is an error answer of Notion.

    .PARAMETER InputObject
        The object to be converted, as Invoke-NotionApiCall or ConvertFrom-Json returns it.

    .EXAMPLE
        @{ object = 'block'; type = 'code' } | ConvertTo-NotionObject

        Returns a block of the type "code".

    .EXAMPLE
        $list = @{
            object  = 'list'
            results = @(
                @{ object = 'block'; type = 'paragraph' }
                @{ object = 'block'; type = 'divider' }
            )
        }
        $list | ConvertTo-NotionObject

        Returns the two blocks of the list.

    .EXAMPLE
        '{ "object": "user", "id": "e450a39e-9051-4d36-bc4e-8581611fc592", "type": "person", "name": "Jane" }' | ConvertFrom-Json | ConvertTo-NotionObject

        Converts JSON, for example an answer that was saved to a file.

    .OUTPUTS
        The class that belongs to the object, or notion_unsupported_object.

    .LINK
        https://developers.notion.com/reference/intro
    #>
    [CmdletBinding()]
    [OutputType([notion_block], [notion_comment], [notion_database], [notion_page], [PagePropertiesBase], [notion_user], [notion_unsupported_object])]
    param (
        [Parameter(Position = 0, Mandatory = $true, ValueFromPipeline = $true, HelpMessage = 'The answer of the Notion API to convert.')]
        [Alias('Object')]
        [AllowNull()]
        [object]$InputObject
    )

    process
    {
        foreach ($item in $InputObject)
        {
            if ($null -eq $item)
            {
                continue
            }

            $value = $item.PSObject.BaseObject
            if ($value.GetType().Assembly -eq [notion_unsupported_object].Assembly)
            {
                Write-Verbose "Already converted: $($value.GetType().Name)"
                $item
                continue
            }
            if ($value -isnot [System.Collections.IDictionary] -and $value -isnot [System.Management.Automation.PSCustomObject])
            {
                throw [System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("A value of the type $($value.GetType().Name) is no Notion object. Convert JSON with ConvertFrom-Json first."),
                    'NoNotionObject',
                    [System.Management.Automation.ErrorCategory]::InvalidType,
                    $item
                )
            }
            if ($item.object -eq 'error')
            {
                throw [System.Management.Automation.ErrorRecord]::new(
                    [System.InvalidOperationException]::new("Notion returned an error: $($item.code) - $($item.message)"),
                    'NotionError',
                    [System.Management.Automation.ErrorCategory]::InvalidResult,
                    $item
                )
            }
            if ($item.object -eq 'list')
            {
                # The result of a calculated rollup is next to the results, which are only the related pages
                $rollup = $item.property_item.rollup
                if ($item.type -eq 'property_item' -and $rollup.type -and $rollup.type -notin 'array', 'unsupported', 'incomplete')
                {
                    [PagePropertiesBase]::ConvertFromPropertyItem($item)
                    continue
                }
                $item.results | ConvertTo-NotionObject
                continue
            }

            Write-Verbose "Converting object '$($item.object)' of type '$($item.type)'"
            $result = $null
            $class = [notion_unsupported_object]::GetObjectClass($item.object)
            if ($class)
            {
                try
                {
                    $result = $class::ConvertFromObject($item)
                }
                catch
                {
                    if (-not $item.id)
                    {
                        throw
                    }
                    Write-Verbose "The object '$($item.id)' could not be read: $($_.Exception.Message)"
                }
            }
            # Only an answer of Notion has an id. Anything else is input of the caller, whose mistakes must show.
            if ($null -eq $result)
            {
                if (-not $item.id)
                {
                    throw [System.Management.Automation.ErrorRecord]::new(
                        [System.ArgumentException]::new("The value is no Notion object that can be read. Its property 'object' is '$($item.object)'."),
                        'UnknownNotionObject',
                        [System.Management.Automation.ErrorCategory]::InvalidData,
                        $item
                    )
                }
                $result = [notion_unsupported_object]::new($item)
            }
            $result
        }
    }
}
