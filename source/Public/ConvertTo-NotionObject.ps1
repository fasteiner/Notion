function ConvertTo-NotionObject
{
    <#
    .SYNOPSIS
        Converts an answer of the Notion API to the classes of this module.

    .DESCRIPTION
        ConvertTo-NotionObject reads the field "object" of the input and returns the matching class,
        for example notion_page, notion_database, notion_block, notion_comment or notion_user.
        A list is resolved, every entry of it is converted and returned on its own.

        An object of a type this module does not know is returned as notion_unsupported_object.
        Its property "original_type" holds the name of the type, "raw" the original data.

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
        Invoke-NotionApiCall -uri '/search' -method POST -body @{ query = 'Tasks' } | ConvertTo-NotionObject

        Returns the pages and databases with "Tasks" in the title.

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
            if ($value -isnot [System.Collections.IDictionary] -and $value -isnot [System.Management.Automation.PSCustomObject])
            {
                Write-Verbose "Already converted: $($value.GetType().Name)"
                $item
                continue
            }

            Write-Verbose "Converting object '$($item.object)' of type '$($item.type)'"
            switch ($item.object)
            {
                'list' { $item.results | ConvertTo-NotionObject }
                'block' { [notion_block]::ConvertFromObject($item) }
                'comment' { [notion_comment]::ConvertFromObject($item) }
                'database' { [notion_database]::ConvertFromObject($item) }
                'page' { [notion_page]::ConvertFromObject($item) }
                'property_item' { [PagePropertiesBase]::ConvertFromObject($item) }
                'user' { [notion_user]::ConvertFromObject($item) }
                default { [notion_unsupported_object]::new($item) }
            }
        }
    }
}
