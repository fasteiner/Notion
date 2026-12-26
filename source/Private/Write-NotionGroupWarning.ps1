function Write-NotionGroupWarning
{
    <#
    .SYNOPSIS
        Warns when an option of a status property ended up in another group than wanted.

    .DESCRIPTION
        Notion takes only the groups To-do, In progress and Complete. An option from a group that was renamed in
        Notion goes into a group that Notion chooses, and Notion does not say so. This function compares the
        properties that were sent with the database that Notion returned.

    .PARAMETER Property
        The properties as they were given to the command.

    .PARAMETER Database
        The database that Notion returned after the change.

    .EXAMPLE
        Write-NotionGroupWarning -Property $databaseProperties -Database $database

        Writes a warning for each status property with options in another group.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param (
        [Parameter(Mandatory = $true, HelpMessage = "The properties that were given")]
        [notion_databaseproperties]$Property,

        [Parameter(Mandatory = $true, HelpMessage = "The database or data source that Notion returned")]
        [object]$Database
    )

    foreach ($entry in $Property.GetEnumerator())
    {
        if ($entry.Value -isnot [notion_status_database_property])
        {
            continue
        }
        # The key is the name or the ID of the property, and the property can have a new name
        $result = @($Database.properties.get_Values()).Where({ $_.name -cin $entry.Key, $entry.Value.name -or $_.id -ceq $entry.Key }, 'First')[0]
        $moved = foreach ($option in $entry.Value.status.options)
        {
            $actual = @($result.status.options).Where({ $_.name -ceq $option.name }, 'First')[0]
            if ($option.group -and $actual.group -and $option.group -cne $actual.group)
            {
                "$($option.name) (from $($option.group) to $($actual.group))"
            }
        }
        if ($moved)
        {
            Write-Warning "Notion takes only the groups To-do, In progress and Complete. It put options of the property '$($entry.Key)' into another group: $($moved -join ', ')"
        }
    }
}
