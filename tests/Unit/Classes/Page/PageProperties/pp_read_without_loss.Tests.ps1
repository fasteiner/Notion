# FILE: pp_read_without_loss.Tests.ps1
# Reads the example answers of the API documentation the way Invoke-RestMethod delivers them (JSON, so a timestamp is a
# [datetime] and a day a string). No token and no request is needed.
Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $projectPath = "$($PSScriptRoot)/../../../../.." | Convert-Path

    if (-not $ProjectName)
    {
        $ProjectName = Get-SamplerProjectName -BuildRoot $projectPath
    }
    $global:moduleName = $ProjectName

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue
    Import-Module -Name "$projectPath/output/module/$ProjectName" -Force -ErrorAction Stop
}

InModuleScope -ModuleName $global:moduleName {
    Describe "Page properties are read without loss" {
        BeforeAll {
            # One property as the API returns it, read through the page's property list.
            function Read-Property([string] $Json)
            {
                $page = "{ `"Field`": $Json }" | ConvertFrom-Json
                return ([notion_pageproperties]::ConvertFromObject($page))["Field"]
            }
            # The property as it would be sent to the API.
            function ConvertTo-Sent($Property)
            {
                return $Property | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json -AsHashtable
            }
        }

        Context "Date" {
            It "Keeps a day without a time as this day" {
                $property = Read-Property '{ "id": "a", "type": "date", "date": { "start": "2026-05-01", "end": "2026-05-03", "time_zone": null } }'
                $property.date.start | Should -BeExactly "2026-05-01"
                $property.date.end | Should -BeExactly "2026-05-03"
            }

            It "Keeps the moment of a timestamp" {
                $property = Read-Property '{ "id": "a", "type": "date", "date": { "start": "2026-05-01T09:30:00.000+02:00", "end": null, "time_zone": null } }'
                $property.date.start | Should -BeExactly "2026-05-01T07:30:00.000Z"
                $property.date.end | Should -BeNullOrEmpty
                (ConvertTo-Sent $property).date.end | Should -Be $null
            }

            It "Keeps the time zone and the local time that belongs to it" {
                $property = Read-Property '{ "id": "a", "type": "date", "date": { "start": "2026-09-15T09:00:00", "end": null, "time_zone": "America/Los_Angeles" } }'
                $property.date.start | Should -BeExactly "2026-09-15T09:00:00.000"
                $property.date.time_zone | Should -BeExactly "America/Los_Angeles"
            }

            It "Reads an empty date as `$null" {
                $property = Read-Property '{ "id": "a", "type": "date", "date": null }'
                $property | Should -BeOfType [notion_date_page_property]
                $property.date | Should -Be $null
                (ConvertTo-Sent $property).date | Should -Be $null
            }
        }

        Context "Number" {
            It "Reads an empty number as `$null, not as 0" {
                $property = Read-Property '{ "id": "a", "type": "number", "number": null }'
                $property | Should -BeOfType [notion_number_page_property]
                $property.number | Should -Be $null
                (ConvertTo-Sent $property).number | Should -Be $null
            }

            It "Keeps <Number>" -ForEach @(@{ Number = 0 }, @{ Number = 3.7 }, @{ Number = -12 }) {
                (Read-Property "{ `"id`": `"a`", `"type`": `"number`", `"number`": $Number }").number | Should -Be $Number
            }
        }

        Context "Select, status and multi select" {
            It "Reads an empty <Type>" -ForEach @(@{ Type = "select" }, @{ Type = "status" }) {
                $property = Read-Property "{ `"id`": `"a`", `"type`": `"$Type`", `"$Type`": null }"
                $property.type | Should -Be $Type
                $property.$Type | Should -Be $null
            }

            It "Reads a chosen <Type>" -ForEach @(@{ Type = "select" }, @{ Type = "status" }) {
                $property = Read-Property "{ `"id`": `"a`", `"type`": `"$Type`", `"$Type`": { `"id`": `"o1`", `"name`": `"Open`", `"color`": `"red`" } }"
                $property.$Type.name | Should -Be "Open"
                $property.$Type.id | Should -Be "o1"
                $property.$Type.color | Should -Be "red"
            }

            It "Reads an empty multi select as an empty list" {
                (Read-Property '{ "id": "a", "type": "multi_select", "multi_select": [] }').multi_select | Should -HaveCount 0
            }
        }

        Context "People" {
            It "Keeps every person with id, name and email" {
                $people = (Read-Property @'
{ "id": "a", "type": "people", "people": [
  { "object": "user", "id": "u1", "type": "person", "name": "Ada", "avatar_url": null, "person": { "email": "ada@example.com" } },
  { "object": "user", "id": "u2" },
  { "object": "group", "id": "g1", "name": "Team" } ] }
'@).people
                $people | Should -HaveCount 3
                $people[0].id | Should -Be "u1"
                $people[0].name | Should -Be "Ada"
                $people[0].person_email | Should -Be "ada@example.com"
                $people[1].id | Should -Be "u2"
                $people[2].object | Should -Be "group"
            }
        }

        Context "Formula" {
            It "Reads a <Type> result" -ForEach @(
                @{ Type = "string"; Json = '"Done"'; Expected = "Done" }
                @{ Type = "number"; Json = "2.5"; Expected = 2.5 }
                @{ Type = "boolean"; Json = "true"; Expected = $true }
            ) {
                $property = Read-Property "{ `"id`": `"a`", `"type`": `"formula`", `"formula`": { `"type`": `"$Type`", `"$Type`": $Json } }"
                $property.formula.$Type | Should -Be $Expected
            }

            It "Reads an empty <Type> result as `$null" -ForEach @(@{ Type = "string" }, @{ Type = "number" }, @{ Type = "boolean" }, @{ Type = "date" }) {
                $property = Read-Property "{ `"id`": `"a`", `"type`": `"formula`", `"formula`": { `"type`": `"$Type`", `"$Type`": null } }"
                $property.formula.type | Should -Be $Type
                $property.formula.$Type | Should -Be $null
            }

            It "Reads a date result with start and end" {
                $property = Read-Property '{ "id": "a", "type": "formula", "formula": { "type": "date", "date": { "start": "2026-09-15", "end": "2026-09-16", "time_zone": null } } }'
                $property.formula.date.start | Should -BeExactly "2026-09-15"
                $property.formula.date.end | Should -BeExactly "2026-09-16"
            }

            It "Reads a result the API cannot compute" {
                $property = Read-Property '{ "id": "a", "type": "formula", "formula": { "type": "unsupported", "unsupported": {} } }'
                $property | Should -BeOfType [notion_formula_page_property]
                $property.formula.type | Should -Be "unsupported"
            }
        }

        Context "Rollup" {
            It "Does not round a number" {
                $property = Read-Property '{ "id": "a", "type": "rollup", "rollup": { "type": "number", "number": 3.7, "function": "average" } }'
                $property.rollup.number | Should -Be 3.7
                $property.rollup.function | Should -Be "average"
            }

            It "Reads an empty number as `$null" {
                (Read-Property '{ "id": "a", "type": "rollup", "rollup": { "type": "number", "number": null, "function": "sum" } }').rollup.number | Should -Be $null
            }

            It "Reads a date with start and end" {
                $property = Read-Property '{ "id": "a", "type": "rollup", "rollup": { "type": "date", "date": { "start": "2026-09-15", "end": null, "time_zone": null }, "function": "latest_date" } }'
                $property.rollup.date.start | Should -BeExactly "2026-09-15"
            }

            It "Keeps the entries of a list" {
                $property = Read-Property '{ "id": "a", "type": "rollup", "rollup": { "type": "array", "array": [ { "type": "number", "number": 1 }, { "type": "number", "number": 2 } ], "function": "show_original" } }'
                $property.rollup.array | Should -HaveCount 2
                $property.rollup.array[1].number | Should -Be 2
            }
        }

        Context "Title" {
            It "Keeps every part of a title with formatting" {
                $property = Read-Property @'
{ "id": "title", "type": "title", "title": [
  { "type": "text", "text": { "content": "One ", "link": null }, "plain_text": "One ", "href": null, "annotations": { "bold": false, "italic": false, "strikethrough": false, "underline": false, "code": false, "color": "default" } },
  { "type": "text", "text": { "content": "bold", "link": null }, "plain_text": "bold", "href": null, "annotations": { "bold": true, "italic": false, "strikethrough": false, "underline": false, "code": false, "color": "default" } } ] }
'@
                $property.title | Should -HaveCount 2
                $property.title.plain_text -join "" | Should -Be "One bold"
            }

            It "Still takes a string and an array of strings" {
                [notion_title_page_property]::new("Hello").title.plain_text | Should -Be "Hello"
                [notion_title_page_property]::new(@("Hello ", "you")).title.plain_text -join "" | Should -Be "Hello you"
            }
        }

        Context "Verification" {
            It "Reads state <State>" -ForEach @(@{ State = "verified" }, @{ State = "expired" }) {
                $property = Read-Property @"
{ "id": "a", "type": "verification", "verification": { "state": "$State",
  "date": { "start": "2026-09-01T09:00:00.000Z", "end": "2026-10-01T09:00:00.000Z", "time_zone": null },
  "verified_by": { "object": "user", "id": "u1" } } }
"@
                $property.verification.state | Should -Be $State
                $property.verification.verified_by.id | Should -Be "u1"
                $property.verification.date.end | Should -BeExactly "2026-10-01T09:00:00.000Z"
            }

            It "Reads an unverified page" {
                $property = Read-Property '{ "id": "a", "type": "verification", "verification": { "state": "unverified", "date": null, "verified_by": null } }'
                $property.verification.state | Should -Be "unverified"
                $property.verification.verified_by | Should -Be $null
                $property.verification.date | Should -Be $null
            }
        }

        Context "Other types" {
            It "Keeps created_time in the format of the API" {
                (Read-Property '{ "id": "a", "type": "created_time", "created_time": "2026-05-01T07:30:00.000Z" }').created_time |
                    Should -BeExactly "2026-05-01T07:30:00.000Z"
            }

            It "Reads an empty <Type> as `$null" -ForEach @(@{ Type = "url" }, @{ Type = "email" }, @{ Type = "phone_number" }) {
                $property = Read-Property "{ `"id`": `"a`", `"type`": `"$Type`", `"$Type`": null }"
                (ConvertTo-Sent $property).$Type | Should -Be $null
                # Not even an empty string: the API refuses that.
                ($property | ConvertTo-Json -EnumsAsStrings) | Should -Match "`"$Type`": null"
            }

            It "Creates a relation from page ids" {
                $property = [notion_relation_page_property]::new(@(@{ id = "p1" }, @{ id = "p2" }))
                $property.relation.id | Should -Be @("p1", "p2")
            }
        }

        Context "What the module does not know" {
            It "Keeps an unknown type with its name, id and raw data" {
                $property = Read-Property '{ "id": "a", "type": "new_type", "new_type": { "value": 5 } }' 3>$null
                $property | Should -BeOfType [notion_unsupported_page_property]
                $property.type | Should -Be "unsupported"
                $property.original_type | Should -Be "new_type"
                $property.id | Should -Be "a"
                $property.raw.new_type.value | Should -Be 5
            }

            It "Keeps the page when one value cannot be converted, and says so" {
                $page = '{ "Bad": { "id": "a", "type": "select", "select": { "id": "o", "name": "X", "color": "no_color" } }, "Good": { "id": "b", "type": "number", "number": 1 } }' | ConvertFrom-Json
                $properties = [notion_pageproperties]::ConvertFromObject($page) 
                $properties["Good"].number | Should -Be 1
                $properties["Bad"] | Should -BeOfType [notion_unsupported_page_property]
                $properties["Bad"].original_type | Should -Be "select"
                $properties["Bad"].raw.select.name | Should -Be "X"
            }

            It "Keeps properties named <Name>" -ForEach @(@{ Name = "Count" }, @{ Name = "Keys" }, @{ Name = "SyncRoot" }) {
                $json = "{ `"$Name`": { `"id`": `"a`", `"type`": `"number`", `"number`": 7 }, `"Other`": { `"id`": `"b`", `"type`": `"number`", `"number`": 1 } }"
                foreach ($page in ($json | ConvertFrom-Json), ($json | ConvertFrom-Json -AsHashtable))
                {
                    $properties = [notion_pageproperties]::ConvertFromObject($page)
                    $properties[$Name].number | Should -Be 7
                    $properties["Other"].number | Should -Be 1
                }
            }

            It "Reads a page without properties" {
                $properties = [notion_pageproperties]::ConvertFromObject([PSCustomObject]@{})
                $properties.Count | Should -Be 0
            }

            It "Takes a property that is converted already" {
                $number = [notion_number_page_property]::new(4)
                $properties = [notion_pageproperties]::ConvertFromObject(@{ Amount = $number })
                [object]::ReferenceEquals($properties["Amount"], $number) | Should -BeTrue
            }
        }
    }
}
