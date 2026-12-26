function Add-NotionPropertyOption
{
    <#
    .SYNOPSIS
        Adds options to the definition of a select, multi-select or status property.

    .DESCRIPTION
        New-NotionSelectDatabaseProperty, New-NotionMultiSelectDatabaseProperty and
        New-NotionStatusDatabaseProperty share this part. The class of the property reads the options and checks
        how many there are.

    .PARAMETER Property
        The property that gets the options.

    .PARAMETER Option
        The options: names, or objects with a name.

    .PARAMETER Parameter
        The parameters of the calling command. Color, Id, Description and Group count for every option that has
        no value of its own.

    .PARAMETER Cmdlet
        $PSCmdlet of the calling command, which reports the errors.

    .EXAMPLE
        Add-NotionPropertyOption -Property $property -Option $options -Parameter $PSBoundParameters -Cmdlet $PSCmdlet

    .OUTPUTS
        Nothing, the property is changed.
    #>
    [CmdletBinding()]
    [OutputType([void])]
    param (
        [Parameter(Mandatory = $true)]
        [DatabasePropertiesBase]$Property,

        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [AllowNull()]
        [object[]]$Option,

        [Parameter(Mandatory = $true)]
        [System.Collections.IDictionary]$Parameter,

        [Parameter(Mandatory = $true)]
        [object]$Cmdlet
    )

    $given = @{}
    foreach ($name in 'Color', 'Id', 'Description', 'Group')
    {
        if ($Parameter.ContainsKey($name))
        {
            $given[$name] = $Parameter[$name]
        }
    }
    if ($given.Group)
    {
        # ValidateSet accepts every case, Notion only this one
        $given.Group = @('To-do', 'In progress', 'Complete').Where({ $_ -eq $given.Group }, 'First')[0]
    }
    if ($given.Id -and $Option.Count -ne 1)
    {
        $Cmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
                [System.ArgumentException]::new("-Id belongs to one option and needs exactly one name."),
                'IdNeedsOneName', [System.Management.Automation.ErrorCategory]::InvalidArgument, $given.Id))
    }
    try
    {
        foreach ($item in $Option)
        {
            $Property.addOption((ConvertTo-NotionOption -InputObject $item @given))
        }
    }
    catch
    {
        # Always ends the command: with only a part of the options, Notion would remove the others
        $Cmdlet.ThrowTerminatingError([System.Management.Automation.ErrorRecord]::new(
                [System.ArgumentException]::new($_.Exception.Message, $_.Exception),
                'InvalidOption', [System.Management.Automation.ErrorCategory]::InvalidArgument, $item))
    }
}
