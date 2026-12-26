function Invoke-TransposeTable {
    <#
    .SYNOPSIS
        Transposes a two-dimensional array (matrix).

    .DESCRIPTION
        Takes a two-dimensional array (matrix) and returns a new array where the rows and columns are swapped.

    .PARAMETER matrix
        The two-dimensional array to transpose. Each element should itself be an array representing a row.

    .OUTPUTS
        array
        Returns a transposed two-dimensional array.

    .EXAMPLE
        $matrix = @( @(1, 2, 3), @(4, 5, 6) )
        $transposed = Invoke-TransposeTable -matrix $matrix
        # $transposed is @( @(1, 4), @(2, 5), @(3, 6) )

    .NOTES
        Useful for converting between row-major and column-major representations of tabular data.
    #>
    [CmdletBinding()]
    [OutputType([object[]])]
    param(
        [Parameter(Mandatory = $true, Position = 0)]
        [Alias("InputObject")]
        [array]$matrix
        )

    # A row with one cell may arrive as the cell itself
    $rows = @(foreach ($row in $matrix) { , @($row) })
    $colCount = ($rows | ForEach-Object { $_.Count } | Measure-Object -Maximum).Maximum

    $result = @(
        for ($i = 0; $i -lt $colCount; $i++)
        {
            # The commas keep cells with several parts and empty cells in their place
            , @(foreach ($row in $rows) { , ($i -lt $row.Count ? $row[$i] : $null) })
        }
    )
    return , $result
}
