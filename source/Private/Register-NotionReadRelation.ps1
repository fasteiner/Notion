function Register-NotionReadRelation
{
    <#
    .SYNOPSIS
        Notes that the relation columns of a database or data source were just read from Notion.

    .DESCRIPTION
        Notion returns the database and the data source of a relation column. Only a command that has just read the
        answer knows that both belong together; then the data source is sent back. In any other object, a script can have
        changed the database before the conversion, so the classes and ConvertTo-NotionObject must not decide this.
        Every command that returns a database or a data source passes it through this function.

    .PARAMETER InputObject
        The converted answer. Objects without columns pass through as they are.

    .EXAMPLE
        [notion_database]::ConvertFromObject($response) | Register-NotionReadRelation

        Returns the database.

    .OUTPUTS
        The input object.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, HelpMessage = "The converted answer")]
        [AllowNull()]
        [object]$InputObject
    )

    process
    {
        if (($InputObject -is [notion_database] -or $InputObject -is [notion_data_source]) -and $InputObject.properties)
        {
            [notion_database_relation_base]::SetFromNotion($InputObject.properties)
        }
        $InputObject
    }
}
