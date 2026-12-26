Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../../.." | Convert-Path

    if (-not $ProjectName) {
        $ProjectName = Get-SamplerProjectName -BuildRoot $script:projectPath
    }
    Write-Debug "ProjectName: $ProjectName"
    $global:moduleName = $ProjectName
    Set-Alias -Name gitversion -Value dotnet-gitversion
    $script:version = (gitversion /showvariable MajorMinorPatch)

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue

    $mut = Import-Module -Name "$script:projectPath/output/module/$ProjectName/$script:version/$ProjectName.psd1" -Force -ErrorAction Stop -PassThru
}

Describe "Add-NotionBlock" {
    InModuleScope $moduleName {
        BeforeEach {
            # Answers like the API: every new block gets an id, the answer has only the first level
            $script:sent = [System.Collections.Generic.List[object]]::new()
            $script:failAt = 0
            Mock Invoke-NotionApiCall {
                $sent.Add([pscustomobject]@{ Uri = $uri; Method = $method; Body = ($body | ConvertTo-Json -Depth 20 -EnumsAsStrings | ConvertFrom-Json) })
                if ($sent.Count -eq $failAt)
                {
                    return $null
                }
                if ($method -eq "GET")
                {
                    return (0..99).ForEach({ [pscustomobject]@{ object = "block"; id = "$($uri.Split('/')[2]).$_"; type = "divider"; divider = @{} } })
                }
                $number = 0
                foreach ($child in $sent[-1].Body.children)
                {
                    $child | Add-Member -NotePropertyName id -NotePropertyValue "r$($sent.Count)-$number"
                    $number++
                    $child
                }
                if ($sent[-1].Body.position)
                {
                    # Like the API: the blocks behind the new ones are part of the answer
                    [pscustomobject]@{ object = "block"; id = "old"; type = "paragraph"; paragraph = @{ rich_text = @(@{ type = "text"; text = @{ content = "old" } }) } }
                }
            }
            function Get-Text($Children)
            {
                $Children.ForEach({ $_.paragraph.rich_text[0].text.content })
            }
        }

        It "Should send nothing the API rejects" {
            $result = New-NotionParagraphBlock -RichText "Hello" | Add-NotionBlock -PageId "page1"

            $sent.Count | Should -Be 1
            $sent[0].Uri | Should -Be "/blocks/page1/children"
            $sent[0].Method | Should -Be "PATCH"
            $sent[0].Body.PSObject.Properties.Name | Should -Be @("children")
            $result | Should -BeOfType "notion_paragraph_block"
            $result.id | Should -Be "r1-0"
        }

        It "Should accept the old name and a page object" {
            $page = [notion_page]::new()
            $page.id = "page2"
            $null = Add-NotionBlockToPage -Page $page -Block (New-NotionDividerBlock)
            $sent[0].Uri | Should -Be "/blocks/page2/children"
        }

        It "Should send <count> blocks in <requests> request(s)" -ForEach @(
            @{ count = 1; requests = 1 }, @{ count = 100; requests = 1 }, @{ count = 101; requests = 2 }, @{ count = 250; requests = 3 }
        ) {
            $blocks = (1..$count).ForEach({ New-NotionParagraphBlock -RichText "text $_" })
            $result = $blocks | Add-NotionBlock -PageId "page1"

            $sent.Count | Should -Be $requests
            Get-Text $sent.Body.children | Should -Be ((1..$count).ForEach({ "text $_" }))
            @($result).Count | Should -Be $count
        }

        It "Should keep the order when many blocks are inserted <where>" -ForEach @(
            @{ where = "at the start"; option = @{ Position = "Start" }; type = "start" }, @{ where = "after a block"; option = @{ After = "block7" }; type = "after_block" }
        ) {
            $blocks = (1..250).ForEach({ New-NotionParagraphBlock -RichText "text $_" })
            $result = Add-NotionBlock -PageId "page1" -Block $blocks @option

            $sent.Body.position.type | Should -Be @($type, $type, $type)
            # every part goes to the same place, so the last one has to be sent first
            (Get-Text $sent[0].Body.children)[0] | Should -Be "text 201"
            (Get-Text $sent[2].Body.children)[0] | Should -Be "text 1"
            $result.ForEach({ $_.paragraph.rich_text[0].plain_text }) | Should -Be ((1..250).ForEach({ "text $_" }))
        }

        It "Should send position and notifications as documented" {
            $null = Add-NotionBlock -BlockId "block1" -Block (New-NotionDividerBlock) -After "block7" -Silent
            $sent[0].Uri | Should -Be "/blocks/block1/children"
            $sent[0].Body.position.after_block.id | Should -Be "block7"
            $sent[0].Body.notifications.mode | Should -Be "silent"
        }

        It "Should refuse Position together with After" {
            { Add-NotionBlock -PageId "p" -Block (New-NotionDividerBlock) -Position Start -After "x" } | Should -Throw "*cannot be used together*"
            $sent.Count | Should -Be 0
        }

        It "Should send nothing with -WhatIf" {
            Add-NotionBlock -PageId "p" -Block (New-NotionDividerBlock) -WhatIf | Should -BeNullOrEmpty
            $sent.Count | Should -Be 0
        }

        It "Should send nothing if there is nothing the API can create" {
            Add-NotionBlock -PageId "p" -Block ([notion_child_page_block]::new("x")) -WarningAction SilentlyContinue | Should -BeNullOrEmpty
            $sent.Count | Should -Be 0
        }

        It "Should stop after a failed request and say what was added (<which>)" -ForEach @(
            @{ which = "first"; option = @{} }, @{ which = "last"; option = @{ Position = "Start" } }
        ) {
            $script:failAt = 2
            $blocks = (1..210).ForEach({ New-NotionDividerBlock })
            $result = Add-NotionBlock -PageId "page1" -Block $blocks @option -ErrorVariable problem -ErrorAction SilentlyContinue

            $sent.Count | Should -Be 2
            $count = $which -eq "first" ? 100 : 10
            @($result).Count | Should -Be $count
            "$problem" | Should -BeLike "*Only the $which $count of 210 blocks*"
        }

        It "Should say what was added with -ErrorAction Stop as well" {
            $script:requests = 0
            Mock Invoke-NotionApiCall {
                $script:requests++
                if ($requests -eq 2)
                {
                    Write-Error "HTTP error 400: broken" -ErrorAction Stop
                }
                return $body.children
            }
            $blocks = (1..250).ForEach({ New-NotionDividerBlock })
            $passedOn = [System.Collections.Generic.List[object]]::new()
            $problem = { Add-NotionBlock -PageId "page1" -Block $blocks -ErrorAction Stop | ForEach-Object { $passedOn.Add($_) } } |
                Should -Throw "*Only the first 100 of 250 blocks*HTTP error 400: broken*" -PassThru

            $requests | Should -Be 2
            $passedOn.Count | Should -Be 100
            $problem.TargetObject.Count | Should -Be 100
        }

        It "Should pass on the error of the first request with -ErrorAction Stop" {
            Mock Invoke-NotionApiCall { Write-Error "HTTP error 404: not found" -ErrorAction Stop }
            { Add-NotionBlock -PageId "page1" -Block (New-NotionDividerBlock) -ErrorAction Stop } | Should -Throw "HTTP error 404: not found"
        }

        It "Should add the other rows of a long table once it exists" {
            $table = (1..230).ForEach({ [pscustomobject]@{ Number = $_ } }) | New-NotionTableBlock
            $null = $table | Add-NotionBlock -PageId "page1"

            $sent.Uri | Should -Be @("/blocks/page1/children", "/blocks/r1-0/children", "/blocks/r1-0/children")
            $sent[0].Body.children[0].table.children.Count | Should -Be 100
            $sent[1].Body.children.Count | Should -Be 100
            $sent[2].Body.children.Count | Should -Be 31
            $sent[2].Body.children[-1].table_row.cells[0][0].text.content | Should -Be "230"
        }

        It "Should add the third level of children in a request of its own" {
            $third = New-NotionToggleBlock -RichText "2" -Children (New-NotionParagraphBlock -RichText "3")
            $second = New-NotionToggleBlock -RichText "1" -Children (New-NotionDividerBlock), $third
            $null = New-NotionToggleBlock -RichText "0" -Children $second | Add-NotionBlock -PageId "page1"

            $sent.Method | Should -Be @("PATCH", "GET", "GET", "PATCH")
            $sent[0].Body.children[0].toggle.children[0].toggle.children[1].toggle.PSObject.Properties.Name | Should -Not -Contain "children"
            $sent[1].Uri | Should -Be "/blocks/r1-0/children"
            $sent[3].Uri | Should -Be "/blocks/r1-0.0.1/children"
            Get-Text $sent[3].Body.children | Should -Be "3"
        }

        It "Should add a table on the third level as a whole" {
            $column = New-NotionColumnBlock -Children (New-NotionDividerBlock), (New-NotionTableBlock -TableData @(, @("a", "b")))
            $null = New-NotionColumnListBlock -Children $column, (New-NotionDividerBlock | New-NotionColumnBlock) | Add-NotionBlock -PageId "page1"

            $sent[0].Body.children[0].column_list.children[0].column.children.type | Should -Be "divider"
            $sent[-1].Body.children[0].table.children.Count | Should -Be 1
        }

        It "Should say if blocks inside a block are missing" {
            $script:failAt = 2
            $table = (1..150).ForEach({ [pscustomobject]@{ Number = $_ } }) | New-NotionTableBlock
            $null = $table | Add-NotionBlock -PageId "page1" -ErrorVariable problem -ErrorAction SilentlyContinue
            "$problem" | Should -BeLike "*at least 51 block(s) inside the block r1-0 are missing*"
        }

        It "Should add a column list inside a block in a request of its own, with its content" {
            $list = "left", "right" | ForEach-Object { New-NotionParagraphBlock -RichText $_ | New-NotionColumnBlock } | New-NotionColumnListBlock
            $null = New-NotionToggleBlock -RichText "t" -Children (New-NotionDividerBlock), $list, (New-NotionDividerBlock) | Add-NotionBlock -PageId "page1"

            $sent.Count | Should -Be 2
            $sent[0].Body.children[0].toggle.children.type | Should -Be "divider"
            $sent[1].Uri | Should -Be "/blocks/r1-0/children"
            $sent[1].Body.children.type | Should -Be @("column_list", "divider")
            $sent[1].Body.children[0].column_list.children.ForEach({ $_.column.children[0].paragraph.rich_text[0].text.content }) | Should -Be @("left", "right")
        }

        It "Should add a long table on the third level in requests of its own, also as the first child" {
            $table = (1..150).ForEach({ [pscustomobject]@{ Number = $_ } }) | New-NotionTableBlock
            $null = New-NotionToggleBlock -RichText "0" -Children (New-NotionToggleBlock -RichText "1" -Children $table) | Add-NotionBlock -PageId "page1"

            $patches = $sent.Where({ $_.Method -eq "PATCH" })
            $patches[0].Body.children[0].toggle.children[0].toggle.PSObject.Properties.Name | Should -Not -Contain "children"
            $patches[1].Body.children[0].table.children.Count | Should -Be 100
            $patches[2].Body.children.Count | Should -Be 51
        }

        It "Should cut the rows of a table that has to stay in its column" {
            $table = (1..150).ForEach({ [pscustomobject]@{ Number = $_ } }) | New-NotionTableBlock
            $null = New-NotionColumnListBlock -Children (New-NotionColumnBlock -Children $table), (New-NotionColumnBlock -Children (New-NotionDividerBlock)) | Add-NotionBlock -PageId "page1"

            $sent[0].Body.children[0].column_list.children[0].column.children[0].table.children.Count | Should -Be 100
            $sent[-1].Body.children.Count | Should -Be 51
        }

        It "Should send at most 1000 blocks in one request, children included" {
            $tables = (1..11).ForEach({ New-NotionTableBlock -TableData (1..100).ForEach({ , @("cell") }) })
            $result = Add-NotionBlock -PageId "page1" -Block $tables

            $sent.Count | Should -Be 2
            ($sent | ForEach-Object { $_.Body.children.Count }) | Should -Be @(9, 2)
            $result.Count | Should -Be 11
        }

        It "Should split a single block with more than 1000 blocks inside, and lose none" {
            $inner = (1..90).ForEach({ New-NotionToggleBlock -RichText "t$_" -Children (1..20).ForEach({ New-NotionDividerBlock }) })
            $null = New-NotionToggleBlock -RichText "outer" -Children $inner | Add-NotionBlock -PageId "page1"

            $patches = $sent.Where({ $_.Method -eq "PATCH" })
            $sizes = $patches.ForEach({ Measure-NotionBlockRequest -Block $_.Body.children })
            ($sizes | Measure-Object -Maximum).Maximum | Should -BeLessOrEqual 1000
            ($sizes | Measure-Object -Sum).Sum | Should -Be (1 + 90 + 90 * 20)
        }

        It "Should keep every request below 500 KB and lose no text: <title>" -ForEach @(
            @{ title = "many long paragraphs"; blocks = { (1..100).ForEach({ New-NotionParagraphBlock -RichText ("a" * 12000) }) }; expected = 1200000 }
            @{ title = "a table with long cells"; blocks = { New-NotionTableBlock -TableData (1..100).ForEach({ , @("a" * 12000) }) }; expected = 1200000 }
            @{ title = "a toggle with long paragraphs"; blocks = { New-NotionToggleBlock -RichText "a" -Children (1..100).ForEach({ New-NotionParagraphBlock -RichText ("a" * 12000) }) }; expected = 1200001 }
            @{ title = "a toggle with a long text and long paragraphs"; blocks = { New-NotionToggleBlock -RichText ("a" * 180000) -Children (1..40).ForEach({ New-NotionParagraphBlock -RichText ("a" * 12000) }) }; expected = 660000 }
            @{ title = "columns with tables"; blocks = { New-NotionColumnListBlock -Children (1..12).ForEach({ New-NotionColumnBlock -Children (New-NotionTableBlock -TableData (1..100).ForEach({ , @("a" * 1000) })) }) }; expected = 1200000 }
        ) {
            $null = Add-NotionBlock -PageId "page1" -Block (& $blocks)

            $patches = $sent.Where({ $_.Method -eq "PATCH" })
            foreach ($patch in $patches)
            {
                Measure-NotionRequestSize -InputObject $patch.Body | Should -BeLessThan 500000
                Measure-NotionBlockRequest -Block $patch.Body.children | Should -BeLessOrEqual 1000
            }
            $json = $patches.ForEach({ ConvertTo-Json -InputObject $_.Body -Depth 100 -Compress }) -join ""
            $text = [regex]::Matches($json, '"content":"(a+)"').ForEach({ $_.Groups[1].Value }) -join ""
            $text.Length | Should -Be $expected
        }

        It "Should warn about a single block that is too large" {
            $block = New-NotionParagraphBlock -RichText ("月" * 190000)
            $null = Add-NotionBlock -PageId "page1" -Block $block -WarningVariable warnings -WarningAction SilentlyContinue
            "$warnings" | Should -BeLike "*paragraph*cannot be divided*500 KB*"
        }

        It "Should reject a list inside the list of blocks and send nothing" {
            $heading = New-NotionHeadingBlock -RichText "a" -Level 1
            $items = @((New-NotionDividerBlock), (New-NotionDividerBlock))
            { Add-NotionBlock -PageId "page1" -Block $heading, $items } | Should -Throw "*notion_block*"
            $sent.Count | Should -Be 0
        }
    }
}
