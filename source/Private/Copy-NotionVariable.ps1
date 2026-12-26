function Copy-NotionVariable
{
    <#
    .SYNOPSIS
    Copy the content of a variable to a new variable

    .DESCRIPTION
    Copy the content of a variable to a new variable, this is useful when you want to create a new variable with the same content as the source variable, without having a reference to the source variable.

    .PARAMETER Variable
    The variable or value that is copied, including everything inside it

    .PARAMETER asHashtable
    Returns the copy as a hashtable instead of an object

    .EXAMPLE
    Copy-NotionVariable -Variable $Variable
    #>
    param (
        [Parameter(Mandatory = $true)]
        [Alias("Object")]
        $Variable,
        [switch]$asHashtable
    )
    return (ConvertTo-Json -InputObject $Variable | ConvertFrom-Json -AsHashtable:$asHashtable)
}
