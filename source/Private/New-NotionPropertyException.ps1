function New-NotionPropertyException
{
    <#
    .SYNOPSIS
        Makes an exception that says which property an error is about.

    .DESCRIPTION
        A page or a database is given with many properties at once. Without the name, nobody knows which one is wrong.

    .PARAMETER Name
        The name of the property.

    .PARAMETER Exception
        The error, which becomes the inner exception.

    .EXAMPLE
        throw New-NotionPropertyException -Name 'Price' -Exception $_.Exception

    .OUTPUTS
        System.ArgumentException
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Only makes an object, changes nothing in Notion.')]
    [CmdletBinding()]
    [OutputType([System.ArgumentException])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyString()]
        [string]$Name,

        [Parameter(Mandatory = $true)]
        [System.Exception]$Exception
    )

    return [System.ArgumentException]::new("The property '$Name' cannot be used. $($Exception.Message)", $Exception)
}
