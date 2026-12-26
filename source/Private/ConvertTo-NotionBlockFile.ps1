function ConvertTo-NotionBlockFile
{
    <#
    .SYNOPSIS
        Converts the value of -File of a file block into a file object.

    .DESCRIPTION
        Accepts a file object, a hashtable or object of the same form, an object that has the file in the field of the
        block type (for example a block that was read), and a URL. Everything else throws.

    .PARAMETER Value
        The value that was given to -File.

    .PARAMETER Type
        The type of the block, for example image.

    .EXAMPLE
        ConvertTo-NotionBlockFile -Value $File -Type image
    #>
    [CmdletBinding()]
    [OutputType([notion_file], [notion_external_file], [object])]
    param (
        [Parameter(Mandatory)]
        [object]$Value,

        [Parameter(Mandatory)]
        [string]$Type
    )

    $file = $Value
    # An object that is a file itself has the field "file", too
    if ($Value -isnot [notion_file] -and $Value.$Type -and $Value.type -notin @('file', 'external', 'file_upload') -or $Value -is [notion_block])
    {
        $file = $Value.$Type
    }
    if ($file -is [notion_file])
    {
        return $file
    }
    if (($file -is [string] -or $file -is [uri]) -and "$file" -match '^https?://')
    {
        return [notion_external_file]::new("$file")
    }
    if (-not $file.type -or $file -is [string])
    {
        throw [System.ArgumentException]::new("'$Value' is neither a file nor a URL. Use an address that starts with http:// or https://, New-NotionFile or Send-NotionFile.")
    }
    return [notion_file]::ConvertFromObject($file)
}
