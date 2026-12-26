function Send-NotionFilePart
{
    <#
    .SYNOPSIS
        Sends the content of a file, in one or more parts.

    .DESCRIPTION
        Reads one part of the file at a time from the disk and sends it. Each part is a temporary
        file: the call can be repeated when Notion asks to slow down, and a file that may only be
        read can be sent as well. The temporary file is always removed. Stops at the first part
        that fails.

    .PARAMETER Source
        The opened file, read from its current position.

    .PARAMETER Name
        The name of the file, for messages.

    .PARAMETER Uri
        The address of the upload.

    .PARAMETER PartSize
        The size of a part in bytes. The last part can be smaller.

    .PARAMETER Count
        The number of parts the file is sent in.

    .OUTPUTS
        The last answer of Notion, nothing if a part failed.

    .EXAMPLE
        Send-NotionFilePart -Source $stream -Name $file.Name -Uri "/file_uploads/$id/send" -PartSize 10MB -Count 3
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param (
        [Parameter(Mandatory = $true)]
        [System.IO.Stream] $Source,

        [Parameter(Mandatory = $true)]
        [string] $Name,

        [Parameter(Mandatory = $true)]
        [string] $Uri,

        [Parameter(Mandatory = $true)]
        [int] $PartSize,

        [Parameter(Mandatory = $true)]
        [int] $Count
    )

    $buffer = [byte[]]::new(1MB)
    $answer = $null
    try
    {
        for ($number = 1; $number -le $Count; $number++)
        {
            Write-Progress -Activity "Uploading $Name" -Status "Part $number of $Count" -PercentComplete (100 * ($number - 1) / $Count)
            $part = [System.IO.FileInfo]::new([System.IO.Path]::GetTempFileName())
            try
            {
                $target = $part.OpenWrite()
                try
                {
                    $left = $PartSize
                    while ($left -gt 0 -and ($read = $Source.Read($buffer, 0, [System.Math]::Min($buffer.Length, $left))) -gt 0)
                    {
                        $target.Write($buffer, 0, $read)
                        $left -= $read
                    }
                }
                finally
                {
                    $target.Dispose()
                }
                $form = @{ file = $part }
                if ($Count -gt 1)
                {
                    $form.part_number = "$number"
                }
                $answer = Invoke-NotionApiCall -uri $Uri -method POST -Form $form
                if ($null -eq $answer)
                {
                    Write-Verbose "Part $number of $Count of '$Name' failed."
                    return
                }
            }
            finally
            {
                $part.Delete()
            }
        }
        return $answer
    }
    finally
    {
        Write-Progress -Activity "Uploading $Name" -Completed
    }
}
