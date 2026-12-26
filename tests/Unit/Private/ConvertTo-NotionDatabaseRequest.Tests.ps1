BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

InModuleScope -ModuleName Notion {
    Describe 'ConvertTo-NotionDatabaseRequest' {
        It 'returns only what was given' {
            $request = ConvertTo-NotionDatabaseRequest -Parameter @{ Title = 'Tasks'; Icon = '🥕'; DatabaseId = 'db1' }

            $request.Keys | Sort-Object | Should -Be 'icon', 'title'
            $request.title[0].text.content | Should -Be 'Tasks'
            $request.icon.emoji | Should -Be '🥕'
            (ConvertTo-NotionDatabaseRequest -Parameter @{}).Count | Should -Be 0
        }

        It 'writes the names of the fields the same with a Turkish culture' {
            $culture = [cultureinfo]::CurrentCulture
            try
            {
                [cultureinfo]::CurrentCulture = 'tr-TR'
                (ConvertTo-NotionDatabaseRequest -Parameter @{ Title = 'Tasks'; Icon = '🥕' }).Keys | Sort-Object | Should -BeExactly 'icon', 'title'
            }
            finally { [cultureinfo]::CurrentCulture = $culture }
        }

        It 'empties a field in a change' {
            $request = ConvertTo-NotionDatabaseRequest -Parameter @{ Title = ''; Description = @(); Icon = $null; Cover = $null }

            $request.title.Count | Should -Be 0
            $request.description.Count | Should -Be 0
            foreach ($name in 'icon', 'cover')
            {
                $request.ContainsKey($name) | Should -BeTrue
                $null -eq $request.$name | Should -BeTrue
            }
        }

        It 'does not change a text that is null' {
            (ConvertTo-NotionDatabaseRequest -Parameter @{ Title = $null; Description = $null }).Count | Should -Be 0
        }

        It 'leaves out what is empty for a new object' {
            (ConvertTo-NotionDatabaseRequest -New -Parameter @{ Title = ''; Description = $null; Icon = $null; Cover = '' }).Count | Should -Be 0
        }

        It 'throws for a value that is no icon' {
            { ConvertTo-NotionDatabaseRequest -Parameter @{ Icon = @{ type = 'nothing' } } } | Should -Throw
        }
    }
}
