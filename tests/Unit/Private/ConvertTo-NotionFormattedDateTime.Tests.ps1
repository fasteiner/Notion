# FILE: ConvertTo-NotionFormattedDateTime.Tests.ps1
Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../.." | Convert-Path

    <#
        If the QA tests are run outside of the build script (e.g with Invoke-Pester)
        the parent scope has not set the variable $ProjectName.
    #>
    if (-not $ProjectName)
    {
        # Assuming project folder name is project name.
        $ProjectName = Get-SamplerProjectName -BuildRoot $script:projectPath
    }
    Write-Debug "ProjectName: $ProjectName"
    $global:moduleName = $ProjectName
    Set-Alias -Name gitversion -Value dotnet-gitversion
    $script:version = (gitversion /showvariable MajorMinorPatch)

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue

    $mut = Import-Module -Name "$script:projectPath/output/module/$ProjectName/$script:version/$ProjectName.psd1" -Force -ErrorAction Stop -PassThru

}

Describe "ConvertTo-NotionFormattedDateTime" {
    InModuleScope $moduleName {
        # Test for valid datetime input
        It "should convert a valid datetime object to the specified format" {
            $inputDate = Get-Date "2023-10-01T12:34:56Z"
            $expected = "2023-10-01T12:34:56.000Z"
            $result = ConvertTo-NotionFormattedDateTime -InputDate $inputDate
            $result | Should -BeExactly $expected
        }
    
        # Test for valid string input
        It "should convert a valid string date to the specified format" {
            $inputDate = "2023-10-01T12:34:56Z"
            $expected = "2023-10-01T12:34:56.000Z"
            $result = ConvertTo-NotionFormattedDateTime -InputDate $inputDate
            $result | Should -BeExactly $expected
        }
    
        It "should leave a day without a time as it is" {
            ConvertTo-NotionFormattedDateTime -InputDate "2023-10-01" | Should -BeExactly "2023-10-01"
        }

        It "should not depend on the culture" {
            $before = [cultureinfo]::CurrentCulture
            try
            {
                [cultureinfo]::CurrentCulture = "fi-FI"
                $inputDate = [datetime]::new(2023, 10, 1, 12, 34, 56, [DateTimeKind]::Utc)
                ConvertTo-NotionFormattedDateTime -InputDate $inputDate | Should -BeExactly "2023-10-01T12:34:56.000Z"
            }
            finally { [cultureinfo]::CurrentCulture = $before }
        }

        # Test for invalid string input
        It "should return $null and log an error for an invalid string date" {
            $inputDate = "invalid-date"
            $result = ConvertTo-NotionFormattedDateTime -InputDate $inputDate -ErrorAction SilentlyContinue
            $result | Should -Be $null
            {ConvertTo-NotionFormattedDateTime -InputDate $inputDate -ErrorAction Stop} | Should -Throw
        }
    
        # Test for unsupported input type
        It "should return $null and log an error for unsupported input type" {
            $inputDate = @{}
            $result = ConvertTo-NotionFormattedDateTime -InputDate $inputDate -ErrorAction SilentlyContinue
            $result | Should -Be $null
            {ConvertTo-NotionFormattedDateTime -InputDate $inputDate -ErrorAction Stop} | Should -Throw
        }
    
    }
}
