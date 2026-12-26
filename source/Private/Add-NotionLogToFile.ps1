function Add-NotionLogToFile
{
    <#
    .SYNOPSIS
        Writes messages of the module to a log file and to the verbose stream.

    .DESCRIPTION
        DEBUG messages are written only if the environment variable LEVEL is DEBUG or VERBOSE, VERBOSE messages only if
        it is VERBOSE. $global:logOFF = $true turns the log off.

    .PARAMETER FileName
        The log file. Without it the message goes to the verbose stream only.

    .PARAMETER Level
        The level of the message: DEBUG, INFO, WARN, ERROR or VERBOSE.

    .PARAMETER Message
        The text or the object to write.

    .EXAMPLE
        "Something was successful" | Add-NotionLogToFile -FileName $log -Level INFO

        Adds a line to the log file.
    #>
    [CmdletBinding()]
    param (
        [Parameter(HelpMessage = "The log file")]
        [string]$FileName,
        [Parameter(Mandatory = $true, HelpMessage = "The level of the message")]
        [ValidateSet("DEBUG", "INFO", "WARN", "ERROR", "VERBOSE")]
        [string]$Level,
        [Parameter(Mandatory = $true, ValueFromPipeline = $true, HelpMessage = "The text or the object to write")]
        [object]$Message
    )

    process
    {
        $isSilent = ($Level -eq "VERBOSE" -and $env:LEVEL -ne "VERBOSE") -or ($Level -eq "DEBUG" -and $env:LEVEL -notin "DEBUG", "VERBOSE")
        if ($global:logOFF -or $isSilent)
        {
            return
        }
        $text = $Message -is [string] ? $Message : "`n$($Message | Out-String)"
        Write-Verbose "$Level - $text"
        if ($FileName)
        {
            # The log is an extra: the command goes on without it.
            $problem = Invoke-NotionQuietly -ArgumentList $FileName, "$((Get-Date).ToString()) - $Level - $text" -ScriptBlock {
                param ($file, $line)
                Add-Content -Path $file -Value $line -Encoding utf8
            }
            if ($problem)
            {
                Write-Warning "The log file $FileName cannot be written: $problem"
            }
        }
    }
}
