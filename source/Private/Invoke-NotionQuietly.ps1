function Invoke-NotionQuietly
{
    <#
    .SYNOPSIS
        Runs a script block and returns its failure instead of reporting it.

    .DESCRIPTION
        PowerShell puts each exception into $Error and into the -ErrorVariable of all callers, even if it is caught. For a
        failed request that is a record with the whole request, headers included. Here the script block gets a pipeline of its
        own, and $Error is put back, so that the command can write one error of its own.

    .PARAMETER ScriptBlock
        What to run. It sees the functions of the module, but not the variables of the caller.

    .PARAMETER ArgumentList
        The arguments of the script block.

    .EXAMPLE
        $response = Invoke-NotionQuietly -ScriptBlock { param ($request) Invoke-WebRequest @request } -ArgumentList $request

        Returns the response, or an error record if there is none.

    .OUTPUTS
        The output of the script block, or a [System.Management.Automation.ErrorRecord].
    #>
    [CmdletBinding()]
    [OutputType([object])]
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute("PSAvoidGlobalVars", "", Justification = "The error list of the session exists only there")]
    param (
        [Parameter(Mandatory = $true, HelpMessage = "The script block to run")]
        [scriptblock]$ScriptBlock,
        [Parameter(HelpMessage = "The arguments of the script block")]
        [object[]]$ArgumentList = @()
    )

    $lastError = $global:Error.Count ? $global:Error[0] : $null
    $shell = [powershell]::Create([System.Management.Automation.RunspaceMode]::CurrentRunspace)
    try
    {
        $null = $shell.AddScript('param ($block, $arguments) try { & $block @arguments 2>&1 } catch { $_ }')
        $shell.AddArgument($ScriptBlock).AddArgument($ArgumentList).Invoke()
    }
    finally
    {
        $shell.Dispose()
        while ($global:Error.Count -and -not [object]::ReferenceEquals($global:Error[0], $lastError))
        {
            $global:Error.RemoveAt(0)
        }
    }
}
