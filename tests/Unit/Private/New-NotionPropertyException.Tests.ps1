BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'New-NotionPropertyException' {
    It 'Should name the property and keep the cause' {
        InModuleScope Notion {
            $cause = [System.InvalidOperationException]::new('It is wrong.')
            $exception = New-NotionPropertyException -Name 'Price' -Exception $cause
            $exception | Should -BeOfType ([System.ArgumentException])
            $exception.Message | Should -Be "The property 'Price' cannot be used. It is wrong."
            $exception.InnerException | Should -Be $cause
        }
    }
}
