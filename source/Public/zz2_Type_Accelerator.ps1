# Get the internal TypeAccelerators class to use its static methods.
$TypeAcceleratorsClass = [psobject].Assembly.GetType(
    'System.Management.Automation.TypeAccelerators'
)
# A type of the same name may be there already. One written in PowerShell is a copy of this module that is
# still loaded (another version, or the same one from another folder): the newest import wins. Any other type
# is not ours to replace.
$ExistingTypeAccelerators = $TypeAcceleratorsClass::Get
foreach ($Type in $ExportableTypes)
{
    $Existing = $ExistingTypeAccelerators[$Type.FullName]
    if ($Existing -and -not $Existing.Assembly.IsDynamic)
    {
        $Message = "Unable to register the class '$($Type.FullName)': " +
        "the name belongs to a type of '$($Existing.Assembly.GetName().Name)'."

        throw [System.Management.Automation.ErrorRecord]::new(
            [System.InvalidOperationException]::new($Message),
            'TypeAcceleratorAlreadyExists',
            [System.Management.Automation.ErrorCategory]::ResourceExists,
            $Type.FullName
        )
    }
}
# Add type accelerators for every exportable type.
foreach ($Type in $ExportableTypes)
{
    $null = $TypeAcceleratorsClass::Remove($Type.FullName)
    $TypeAcceleratorsClass::Add($Type.FullName, $Type)
}
# Remove type accelerators when the module is removed, but only those that still are this copy's.
$MyInvocation.MyCommand.ScriptBlock.Module.OnRemove = {
    foreach ($Type in $ExportableTypes)
    {
        if ([object]::ReferenceEquals($TypeAcceleratorsClass::Get[$Type.FullName], $Type))
        {
            $null = $TypeAcceleratorsClass::Remove($Type.FullName)
        }
    }
}.GetNewClosure()
