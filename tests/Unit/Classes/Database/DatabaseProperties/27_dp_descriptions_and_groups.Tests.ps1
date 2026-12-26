Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../../../.." | Convert-Path
    if (-not $ProjectName)
    {
        $ProjectName = Get-SamplerProjectName -BuildRoot $script:projectPath
    }
    $global:moduleName = $ProjectName
    Set-Alias -Name gitversion -Value dotnet-gitversion
    $script:version = (gitversion /showvariable MajorMinorPatch)
    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue
    Import-Module -Name "$script:projectPath/output/module/$ProjectName/$script:version/$ProjectName.psd1" -Force -ErrorAction Stop
}

Describe "Fields of database properties" {
    BeforeAll {
        function Read-Property
        {
            param ([string] $Json)
            [notion_databaseproperties]::ConvertFromObject(('{"Column":' + $Json + '}' | ConvertFrom-Json))["Column"]
        }
        # The property as it is sent
        function Get-Sent
        {
            param ($Property)
            $Property | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json -AsHashtable
        }
    }

    It "keeps the description of the column" {
        $property = Read-Property '{"id":"a","name":"Column","description":"How long it takes","type":"number","number":{"format":"number"}}'
        $property.description | Should -Be "How long it takes"
        (Get-Sent $property).description | Should -Be "How long it takes"
    }

    It "sends null and not an empty text without a description, because Notion refuses an empty text" {
        $sent = Get-Sent (Read-Property '{"id":"a","name":"Column","description":null,"type":"number","number":{"format":"number"}}')
        $null -eq $sent.description | Should -BeTrue
    }

    It "reads the number format <Format>" -ForEach @(
        @{ Format = "vietnamese_dong" }
        @{ Format = "pakistani_rupee" }
        @{ Format = "nigerian_naira" }
        @{ Format = "bitcoin" }
    ) {
        $sent = Get-Sent (Read-Property ('{"id":"a","name":"Column","type":"number","number":{"format":"' + $Format + '"}}'))
        $sent.number.format | Should -Be $Format
    }

    It "keeps the description of the options of <Type>" -ForEach @(
        @{ Type = "select" }
        @{ Type = "multi_select" }
        @{ Type = "status" }
    ) {
        $sent = Get-Sent (Read-Property ('{"id":"a","name":"Column","type":"' + $Type + '","' + $Type + '":{"options":[{"id":"o1","name":"High","color":"red","description":"Do it now"},{"id":"o2","name":"Low","color":"gray","description":null}],"groups":[]}}'))
        $sent.$Type.options.Count | Should -Be 2
        $sent.$Type.options[0].id | Should -Be "o1"
        $sent.$Type.options[0].name | Should -Be "High"
        $sent.$Type.options[0].color | Should -Be "red"
        $sent.$Type.options[0].description | Should -Be "Do it now"
        $null -eq $sent.$Type.options[1].description | Should -BeTrue
    }

    It "adds an option with a description to <Type>" -ForEach @(
        @{ Type = "select" }
        @{ Type = "multi_select" }
        @{ Type = "status" }
    ) {
        $property = InModuleScope $moduleName -Parameters @{ Type = $Type } { ("notion_$($Type)_database_property" -as [type])::new() }
        $property.addOption(@{ name = "High"; color = "red"; description = "Do it now" })
        $sent = Get-Sent $property
        $sent.$Type.options[0].name | Should -Be "High"
        $sent.$Type.options[0].color | Should -Be "red"
        $sent.$Type.options[0].description | Should -Be "Do it now"
    }

    It "refuses an option without id and name" {
        { [notion_select_database_property]::new().addOption(@{ color = "red" }) } | Should -Throw
    }

    Context "Status" {
        BeforeAll {
            $script:status = Read-Property '{"id":"a","name":"Column","type":"status","status":{"default_option":"Doing","options":[{"id":"o1","name":"Doing","color":"blue","description":null},{"id":"o2","name":"Orphan","color":"gray","description":null}],"groups":[{"id":"g1","name":"To-do","color":"gray","option_ids":[]},{"id":"g2","name":"In progress","color":"blue","option_ids":["o1"]}]}}'
        }

        It "reads the default option" {
            $status.status.default_option | Should -Be "Doing"
        }

        It "tells the group of an option" {
            $status.status.options[0].group | Should -Be "In progress"
        }

        It "adds an option to a group" {
            $property = [notion_status_database_property]::new()
            $property.addOption(@{ name = "Shipped"; group = "Complete" })
            $property.ToRequest().status.options[0].group | Should -Be "Complete"
        }
    }
}

Describe "Database property <Type>" -ForEach @(
    @{ Type = "location" }
    @{ Type = "last_visited_time" }
) {
    It "is read and keeps its type" {
        $json = '{{"Column":{{"id":"abc","name":"Column","description":null,"type":"{0}","{0}":{{}}}}}}' -f $Type
        $property = [notion_databaseproperties]::ConvertFromObject(($json | ConvertFrom-Json))["Column"]
        $property.GetType().Name | Should -Be "notion_$($Type)_database_property"
        $sent = $property | ConvertTo-Json -EnumsAsStrings | ConvertFrom-Json -AsHashtable
        $sent.type | Should -Be $Type
        $sent[$Type].Count | Should -Be 0
    }
}

Describe "Descriptions and groups in a request" {
    BeforeAll {
        $json = '{"Column":{"id":"a","name":"Column","description":"about","type":"status","status":{"default_option":"A","options":[{"id":"o1","name":"A","color":"red","description":"first"},{"id":"o2","name":"B","color":"blue","description":null}],"groups":[{"id":"g1","name":"Complete","color":"green","option_ids":["o1"]}]}}}'
    }
    BeforeEach {
        $properties = [notion_databaseproperties]::ConvertFromObject(($json | ConvertFrom-Json))
    }

    It "sends the descriptions, and nothing for what is empty" {
        $request = $properties.ToRequest().Column
        $request.description | Should -Be "about"
        $request.status.Keys | Should -Be "options"
        $request.status.options[0].description | Should -Be "first"
        $request.status.options[1].Keys | Should -Not -Contain "description"
    }

    It "sends the group of an option that was read, because the option is new in another database" {
        $properties["Column"].status.options[1].group = "In progress"
        $options = $properties.ToRequest().Column.status.options
        $options.group | Should -Be @("Complete", "In progress")
    }

    It "sends a group that was renamed in Notion only if it was changed, because Notion takes only the original names" {
        $renamed = [notion_databaseproperties]::ConvertFromObject(($json.Replace('"name":"Complete"', '"name":"Shipped"') | ConvertFrom-Json))
        $option = $renamed["Column"].status.options[0]
        $option.group | Should -Be "Shipped"
        $renamed.ToRequest().Column.status.options[0].Keys | Should -Not -Contain "group"
        $option.group = "To-do"
        $renamed.ToRequest().Column.status.options[0].group | Should -Be "To-do"
    }

    It "sends no description if the caller gave none, because null would delete the one in Notion" {
        $properties = [notion_databaseproperties]::ConvertFromObject(@{
                Estimate = @{ type = "number"; number = @{ format = "euro" } }
                Priority = @{ type = "select"; select = @{ options = @(@{ name = "High" }) } }
            })
        $request = $properties.ToRequest()
        $request.Estimate.Keys | Should -Be "number"
        ($request.Priority.select.options[0].Keys | Sort-Object) -join "," | Should -Be "name"
    }

    It "takes up to 1000 options for <_>" -ForEach "select", "multi_select", "status" {
        $property = InModuleScope $moduleName -Parameters @{ Type = $_ } { ("notion_$($Type)_database_property" -as [type])::new() }
        1..1000 | ForEach-Object { $property.addOption(@{ name = "o$_" }) }
        { $property.addOption(@{ name = "one too many" }) } | Should -Throw "*1000 options*"
    }

    It "removes a description that was set to an empty text" {
        $properties["Column"].description = ""
        $properties["Column"].status.options[0].description = ""
        $request = $properties.ToRequest().Column
        $request.ContainsKey("description") | Should -BeTrue
        $null -eq $request.description | Should -BeTrue
        $request.status.options[0].ContainsKey("description") | Should -BeTrue
        $null -eq $request.status.options[0].description | Should -BeTrue
    }

    It "removes the description of an option given with an empty text to <_>" -ForEach "select", "multi_select", "status" {
        $properties = [notion_databaseproperties]::ConvertFromObject(@{ Column = @{ type = $_; $_ = @{ options = @(@{ name = "A"; description = "" }) } } })
        $option = $properties.ToRequest().Column.$_.options[0]
        $option.ContainsKey("description") | Should -BeTrue
        $null -eq $option.description | Should -BeTrue
    }

    It "sends for an option of <_> only what was given, because Notion keeps the rest" -ForEach "select", "multi_select", "status" {
        $properties = [notion_databaseproperties]::ConvertFromObject(@{ Column = @{ type = $_; $_ = @{ options = @(@{ name = "A" }, @{ id = "o1" }) } } })
        $options = $properties.ToRequest().Column.$_.options
        $options[0].Keys | Should -Be "name"
        $options[1].Keys | Should -Be "id"
    }

    It "sends no list of options for <_> when none was given, because an empty list removes all options" -ForEach "select", "multi_select", "status" {
        $properties = [notion_databaseproperties]::ConvertFromObject(@{ Column = @{ type = $_; $_ = @{} } })
        $properties.ToRequest().Column.$_.Count | Should -Be 0
    }

    It "keeps the description and the new name of a definition without a type" {
        $properties = [notion_databaseproperties]::ConvertFromObject(@{ Price = @{ number = @{ format = "euro" }; description = "Net"; name = "Net price" } })
        $request = $properties.ToRequest().Price
        $request.number.format | Should -Be "euro"
        $request.description | Should -Be "Net"
        $request.name | Should -Be "Net price"
    }

    It "takes the options of <_> as texts" -ForEach "select", "multi_select", "status" {
        $properties = [notion_databaseproperties]::ConvertFromObject(@{ Column = @{ type = $_; $_ = @{ options = @("Low", "High") } } })
        $properties["Column"].$_.addOption("Highest")
        $options = $properties.ToRequest().Column.$_.options
        $options.name | Should -Be @("Low", "High", "Highest")
        $options[0].Keys | Should -Be "name"
    }

    It "refuses an empty text as an option of <_>" -ForEach "select", "multi_select", "status" {
        $property = "notion_$($_)_database_property" -as [type] | ForEach-Object { $_::new() }
        { $property.addOption("") } | Should -Throw
    }

    It "does not send <_>, the API refuses it" -ForEach "location", "last_visited_time" {
        $column = '{"Column":{"id":"a","name":"Column","type":"' + $_ + '","' + $_ + '":{}}}'
        $properties = [notion_databaseproperties]::ConvertFromObject(($column | ConvertFrom-Json))
        $properties.ToRequest().Count | Should -Be 0
        $properties.GetSkipped() | Should -Be "Column"
    }
}
