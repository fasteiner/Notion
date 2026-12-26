function Send-NotionFilePart
{
    <#
    .SYNOPSIS
        Sends a large file in parts.

    .DESCRIPTION
        Reads one part of the file at a time from the disk and sends it. Each part is a temporary
        file, so that the call can be repeated when Notion asks to slow down. The temporary file is
        always removed. Stops at the first part that fails.

    .PARAMETER File
        The file to send.

    .PARAMETER Uri
        The address of the upload.

    .PARAMETER PartSize
        The size of a part in bytes. The last part can be smaller.

    .PARAMETER Count
        The number of parts.

    .OUTPUTS
        [bool] $true if every part was sent.

    .EXAMPLE
        Send-NotionFilePart -File $file -Uri "/file_uploads/$id/send" -PartSize 10MB -Count 3
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $true)]
        [System.IO.FileInfo] $File,

        [Parameter(Mandatory = $true)]
        [string] $Uri,

        [Parameter(Mandatory = $true)]
        [int] $PartSize,

        [Parameter(Mandatory = $true)]
        [int] $Count
    )

    $buffer = [byte[]]::new(1MB)
    $source = $File.OpenRead()
    try
    {
        for ($number = 1; $number -le $Count; $number++)
        {
            Write-Progress -Activity "Uploading $($File.Name)" -Status "Part $number of $Count" -PercentComplete (100 * ($number - 1) / $Count)
            $part = [System.IO.FileInfo]::new([System.IO.Path]::GetTempFileName())
            try
            {
                $target = $part.OpenWrite()
                try
                {
                    $left = $PartSize
                    while ($left -gt 0 -and ($read = $source.Read($buffer, 0, [System.Math]::Min($buffer.Length, $left))) -gt 0)
                    {
                        $target.Write($buffer, 0, $read)
                        $left -= $read
                    }
                }
                finally
                {
                    $target.Dispose()
                }
                $answer = Invoke-NotionApiCall -uri $Uri -method POST -Form @{ file = $part; part_number = "$number" }
                if ($null -eq $answer)
                {
                    Write-Verbose "Part $number of $Count of '$($File.Name)' failed."
                    return $false
                }
            }
            finally
            {
                $part.Delete()
            }
        }
        return $true
    }
    finally
    {
        $source.Dispose()
        Write-Progress -Activity "Uploading $($File.Name)" -Completed
    }
}
