<#
    A status property that was read from one database and is made in another one. A request without the
    group puts the option into "To-do", and Notion does not say so.
#>
BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'The groups of a status property that was read' {
    BeforeAll {
        Start-NotionTestServer

        # A database with the options A to C in the groups given
        function Get-Answer
        {
            param ([string[]]$Group)
            $number = 0
            $groups = foreach ($name in $Group) { @{ id = "g$number"; name = $name; color = 'gray'; option_ids = @("o$('ABC'[$number++])") } }
            @{
                object = 'database'; id = 'd1'; parent = @{ type = 'page_id'; page_id = 'p1' }
                properties = @{
                    Name   = @{ id = 'title'; name = 'Name'; type = 'title'; title = @{} }
                    Status = @{ id = 'x'; name = 'Status'; type = 'status'; status = @{ options = @('A', 'B', 'C' | ForEach-Object { @{ id = "o$_"; name = $_; color = 'red' } }); groups = @($groups) } }
                }
            }
        }
        function Get-Source
        {
            param ([string[]]$Group)
            InModuleScope Notion -Parameters @{ Json = (Get-Answer $Group | ConvertTo-Json -Depth 12) } { [notion_database]::ConvertFromObject(($Json | ConvertFrom-Json)).properties }
        }
        $known = 'To-do', 'In progress', 'Complete'
        $parent = New-NotionParent -Type page_id -Id 'p1'
    }
    AfterAll { Stop-NotionTestServer }
    BeforeEach { Clear-NotionTestServer }

    Context '<Name>' -ForEach @(
        @{ Name = 'New-NotionDatabase'; Call = { param ($source) New-NotionDatabase -Parent $parent -Title 'Copy' -Properties $source -WarningVariable +script:warning -WarningAction SilentlyContinue } }
        @{ Name = 'Update-NotionDatabase'; Call = { param ($source) Update-NotionDatabase -DatabaseId 'd1' -Properties $source -WarningVariable +script:warning -WarningAction SilentlyContinue } }
    ) {
        BeforeEach { $script:warning = @() }

        It 'Should send the groups' {
            Add-NotionTestResponse -Body (Get-Answer $known)

            $null = & $Call (Get-Source $known)

            ((Get-NotionTestRequest).Text | ConvertFrom-Json).properties.Status.status.options.group | Should -Be $known
            $script:warning | Should -BeNullOrEmpty
        }

        It 'Should warn when Notion puts an option into another group' {
            # A new property: Notion does not take the name "Doing"
            $answer = Get-Answer $known
            $answer.properties.Status.status.groups[0].option_ids = 'oA', 'oB'
            $answer.properties.Status.status.groups[1].option_ids = @()
            Add-NotionTestResponse -Body $answer

            $null = & $Call (Get-Source 'To-do', 'Doing', 'Complete')

            $sent = ((Get-NotionTestRequest).Text | ConvertFrom-Json).properties.Status.status.options
            $sent[1].PSObject.Properties.Name | Should -Not -Contain 'group'
            "$script:warning" | Should -Match "Status.*B.*Doing.*To-do"
            "$script:warning" | Should -Not -Match "[AC] \(from"
        }
    }

    It 'Should not warn when an existing property has a group with a name of its own' {
        Add-NotionTestResponse -Body (Get-Answer 'To-do', 'Doing', 'Complete')

        $null = Update-NotionDatabase -DatabaseId 'd1' -Properties (Get-Source 'To-do', 'Doing', 'Complete') -WarningVariable warning

        $warning | Should -BeNullOrEmpty
    }
}
