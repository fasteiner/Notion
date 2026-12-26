BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

BeforeAll {
    # As the API returns it with the version 2025-09-03: https://developers.notion.com/reference/data-source
    $json = @'
{ "object": "data_source", "id": "bc1211ca-e3f1-4939-ae34-5260b16f627c",
  "created_time": "2021-07-08T23:50:00.000Z", "last_edited_time": "2021-07-08T23:51:00.000Z",
  "created_by": { "object": "user", "id": "45ee8d13-687b-47ce-a5ca-6e2e45548c4b" },
  "last_edited_by": { "object": "user", "id": "6794760a-1f15-45cd-9c65-0dfe42f5135a" },
  "title": [ { "type": "text", "text": { "content": "Tasks", "link": null }, "plain_text": "Tasks", "href": null,
    "annotations": { "bold": false, "italic": false, "strikethrough": false, "underline": false, "code": false, "color": "default" } } ],
  "description": [], "icon": { "type": "emoji", "emoji": "x" }, "cover": null, "is_inline": false, "database_type": null,
  "properties": {
    "Name": { "id": "title", "name": "Name", "description": null, "type": "title", "title": {} },
    "Price": { "id": "wPBS", "name": "Price", "description": null, "type": "number", "number": { "format": "euro" } },
    "New": { "id": "neWt", "name": "New", "description": null, "type": "new_type", "new_type": { "value": 5 } } },
  "parent": { "type": "database_id", "database_id": "6ee911d9-189c-4844-93e8-260c1438b6e4" },
  "database_parent": { "type": "page_id", "page_id": "98ad959b-2b6a-4774-80ee-00246fb0ea9b" },
  "url": "https://www.notion.so/bc1211cae3f14939ae34260b16f627c", "public_url": null, "in_trash": false, "archived": false }
'@
}

Describe 'notion_data_source' {
    It 'is read as the API returns it' {
        $source = [notion_data_source]::ConvertFromObject(($json | ConvertFrom-Json))

        $source.object | Should -Be 'data_source'
        $source.id | Should -Be 'bc1211ca-e3f1-4939-ae34-5260b16f627c'
        $source.title.plain_text | Should -Be 'Tasks'
        $source.description.Count | Should -Be 0
        $source.icon.emoji | Should -Be 'x'
        $source.cover | Should -BeNullOrEmpty
        $source.created_time | Should -BeExactly '2021-07-08T23:50:00.000Z'
        $source.last_edited_time | Should -BeExactly '2021-07-08T23:51:00.000Z'
        $source.created_by.id | Should -Be '45ee8d13-687b-47ce-a5ca-6e2e45548c4b'
        $source.last_edited_by.id | Should -Be '6794760a-1f15-45cd-9c65-0dfe42f5135a'
        $source.parent.database_id | Should -Be '6ee911d9-189c-4844-93e8-260c1438b6e4'
        $source.database_parent.page_id | Should -Be '98ad959b-2b6a-4774-80ee-00246fb0ea9b'
        $source.in_trash | Should -BeFalse
        $null -eq $source.public_url | Should -BeTrue
        $null -eq $source.database_type | Should -BeTrue
    }

    It 'has the columns of a database, and keeps an unknown one without sending it' {
        $source = [notion_data_source]::ConvertFromObject(($json | ConvertFrom-Json))

        $source.properties | Should -BeOfType [notion_databaseproperties]
        $source.properties['Price'].number.format | Should -Be 'euro'
        $source.properties['New'].original_type | Should -Be 'new_type'
        $source.properties.GetSkipped() | Should -Be 'New'
        $source.properties.ToRequest().ContainsKey('New') | Should -BeFalse
    }

    It 'stays the same from the class to JSON and back' {
        $first = [notion_data_source]::ConvertFromObject(($json | ConvertFrom-Json))
        $again = [notion_data_source]::ConvertFromObject(($first | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json))

        $again.title.plain_text | Should -Be 'Tasks'
        $again.properties['Price'].number.format | Should -Be 'euro'
        $again.parent.database_id | Should -Be $first.parent.database_id
        $again.database_parent.page_id | Should -Be $first.database_parent.page_id
    }

    It 'keeps what Notion tells about an external database, whose parent is another data source' {
        $value = @'
{ "object": "data_source", "id": "d2", "title": [], "properties": {},
  "parent": { "type": "data_source_id", "data_source_id": "d1", "database_id": "db1" },
  "sync_metadata": { "external_database_sync": { "sync_id": "s1", "provider": "github" } } }
'@ | ConvertFrom-Json
        $source = [notion_data_source]::ConvertFromObject($value)

        $source.parent | Should -BeOfType [notion_data_source_parent]
        $source.parent.data_source_id | Should -Be 'd1'
        $source.parent.database_id | Should -Be 'db1'
        $source.sync_metadata.external_database_sync.provider | Should -Be 'github'
    }

    It 'does not make up what a partial data source does not have' {
        $source = [notion_data_source]::ConvertFromObject([pscustomobject]@{ object = 'data_source'; id = 'd1' })

        $source.id | Should -Be 'd1'
        foreach ($name in 'created_time', 'last_edited_time', 'parent', 'database_parent', 'url')
        {
            $null -eq $source.$name | Should -BeTrue -Because $name
        }
    }

    It 'stays the same object, and nothing stays nothing' {
        $source = [notion_data_source]::ConvertFromObject(($json | ConvertFrom-Json))
        [object]::ReferenceEquals([notion_data_source]::ConvertFromObject($source), $source) | Should -BeTrue
        $null -eq [notion_data_source]::ConvertFromObject($null) | Should -BeTrue
    }

    It 'is not made of <Case>' -ForEach @(
        @{ Case = 'a database'; Value = [pscustomobject]@{ object = 'database'; id = 'd1' } }
        @{ Case = 'a text'; Value = 'd1' }
    ) {
        { [notion_data_source]::ConvertFromObject($Value) } | Should -Throw '*data source*'
    }

    It 'is found by ConvertTo-NotionObject' {
        $json | ConvertFrom-Json | ConvertTo-NotionObject | Should -BeOfType [notion_data_source]
    }
}

Describe 'notion_data_source_parent' {
    It 'is read from <Case>' -ForEach @(
        @{ Case = 'the parent of a page'; Value = [pscustomobject]@{ type = 'data_source_id'; data_source_id = 'd1'; database_id = 'db1' }; Database = 'db1' }
        @{ Case = 'a parent without the database'; Value = @{ type = 'data_source_id'; data_source_id = 'd1' }; Database = $null }
        @{ Case = 'a data source'; Value = [pscustomobject]@{ object = 'data_source'; id = 'd1' }; Database = $null }
    ) {
        $parent = [notion_parent]::ConvertFromObject($Value)
        $parent | Should -BeOfType [notion_data_source_parent]
        $parent.type | Should -Be 'data_source_id'
        $parent.data_source_id | Should -Be 'd1'
        $parent.database_id | Should -Be $Database
    }

    It 'does not change the values of the other types of a parent' {
        [int[]][notion_parent_type[]]('database_id', 'page_id', 'workspace', 'block_id') | Should -Be 0, 1, 2, 3
    }

    It 'is created by its type' {
        [notion_parent]::Create('data_source_id', 'd1').data_source_id | Should -Be 'd1'
    }

    It 'is sent without the database, which Notion only returns' {
        $parent = [notion_data_source_parent]::ConvertFromObject(@{ type = 'data_source_id'; data_source_id = 'd1'; database_id = 'db1' })
        $request = $parent.ToRequest()
        $request.Keys | Sort-Object | Should -Be 'data_source_id', 'type'
        $request.data_source_id | Should -Be 'd1'
        $request.type | Should -Be 'data_source_id'
    }
}

Describe 'A parent in a request' {
    It 'has only its type and the id: <Type>' -ForEach @(
        @{ Type = 'database_id'; Id = 'x1' }
        @{ Type = 'page_id'; Id = 'x1' }
        @{ Type = 'block_id'; Id = 'x1' }
        @{ Type = 'data_source_id'; Id = 'x1' }
        @{ Type = 'workspace'; Id = $true }
    ) {
        $request = [notion_parent]::Create($Type, 'x1').ToRequest()
        $request.Count | Should -Be 2
        $request.type | Should -BeOfType [string]
        $request.type | Should -Be $Type
        $request[$Type] | Should -Be $Id
    }
}

Describe 'The API version of data sources' {
    It 'is one constant of the module, and the default stays' {
        InModuleScope Notion { $script:NotionDataSourceVersion } | Should -BeExactly '2025-09-03'
    }

    It 'is sent with a request that uses it, and not with the next one' {
        Start-NotionTestServer
        try
        {
            Add-NotionTestResponse -Body $json
            Add-NotionTestResponse -Body @{ object = 'user'; id = 'u1' }
            $null = Invoke-NotionApiCall -Uri '/data_sources/d1' -APIVersion (InModuleScope Notion { $script:NotionDataSourceVersion })
            $null = Invoke-NotionApiCall -Uri '/users/me'
            (Get-NotionTestRequest).ForEach({ $_.Headers['Notion-Version'] }) | Should -Be '2025-09-03', '2022-06-28'
        }
        finally { Stop-NotionTestServer }
    }
}
