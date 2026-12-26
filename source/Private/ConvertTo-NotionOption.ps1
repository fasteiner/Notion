function ConvertTo-NotionOption
{
    <#
    .SYNOPSIS
        Reads an option of a select, multi-select or status property from what a command was given.

    .DESCRIPTION
        An option is a name (a text or another plain value, such as a number) or an object with a name, and
        possibly with a color and an ID: a hashtable, an object, or an option of a property that was read.
        The result has only the fields that were given. An object without a name throws.

        The color becomes a text, because PowerShell converts one enum into another by number, not by name.

    .PARAMETER InputObject
        The name or the object to read.

    .PARAMETER Color
        The color for an option that has none of its own.

    .PARAMETER Id
        The ID for an option that has none of its own.

    .PARAMETER Description
        The description for an option that has none of its own. An empty text is a description, too: it removes
        the one in Notion. $null is the same as not given.

    .PARAMETER Group
        The group for a status option that has none of its own.

    .EXAMPLE
        ConvertTo-NotionOption -InputObject @{ name = 'Low'; color = 'green' }

    .OUTPUTS
        [hashtable]
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true, Position = 0)]
        [AllowNull()]
        [AllowEmptyString()]
        [object]$InputObject,

        [Parameter()]
        [string]$Color,

        [Parameter()]
        [string]$Id,

        [Parameter()]
        [AllowNull()]
        [object]$Description,

        [Parameter()]
        [string]$Group
    )

    $given = $InputObject -is [string] -or $InputObject -is [System.ValueType] ? @{ name = $InputObject } : $InputObject
    if (-not "$($given.name)")
    {
        throw [System.ArgumentException]::new("An option needs a name.")
    }
    $option = @{ name = "$($given.name)" }
    if ("$($given.color)" -or $Color)
    {
        $option.color = "$($given.color)" ? "$($given.color)" : $Color
    }
    if ($given.id -or $Id)
    {
        $option.id = $given.id ? "$($given.id)" : $Id
    }
    # Left out if not given: Notion keeps the description and the group it has
    if ($null -ne $given.description)
    {
        $option.description = $given.description
    }
    elseif ($null -ne $Description)
    {
        $option.description = "$Description"
    }
    if ($null -ne $given.group)
    {
        $option.group = $given.group
    }
    elseif ($Group)
    {
        $option.group = $Group
    }
    if ($option.group -and -not ($InputObject -is [notion_status_option] -and $InputObject.group -and $InputObject.group -ceq $InputObject.read_group))
    {
        # Notion refuses another case. A group that was read stays, it can have a name of its own.
        $option.group = @('To-do', 'In progress', 'Complete').Where({ $_ -eq $option.group }, 'First')[0] ?? $option.group
    }
    if ($InputObject -is [notion_status_option])
    {
        # Shows whether the group was changed after reading. A name of its own is refused by Notion.
        $option.read_group = $InputObject.read_group
    }
    return $option
}
