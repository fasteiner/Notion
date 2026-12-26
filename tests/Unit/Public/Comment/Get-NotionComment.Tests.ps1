# FILE: Get-NotionComment.Tests.ps1
Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../../.." | Convert-Path

    <#
        If the tests are run outside of the build script (e.g with Invoke-Pester)
        the parent scope has not set the variable $ProjectName.
    #>
    if (-not $ProjectName)
    {
        # Assuming project folder name is project name.
        $ProjectName = Get-SamplerProjectName -BuildRoot $script:projectPath
    }
    $global:moduleName = $ProjectName

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue

    $mut = Import-Module -Name "$script:projectPath/output/module/$ProjectName" -Force -ErrorAction Stop -PassThru
}

BeforeAll {
    . "$PSScriptRoot/Comment.Fixtures.ps1"
}

Describe "Get-NotionComment" {
    BeforeEach {
        Mock -ModuleName $global:moduleName Invoke-NotionApiCall {
            @((New-TestCommentResponse -Id "c1" -Text "First"), (New-TestCommentResponse -Id "c2" -Text "Second"))
        }
    }

    Context "Parameter set PageId" {
        It "Should take a page id from the pipeline as it is" {
            $null = "page-1" | Get-NotionComment

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $QueryParameter.block_id -eq "page-1"
            }
        }

        It "Should list the comments of a page" {
            $result = Get-NotionComment -PageId "page-1"

            $result.Count | Should -Be 2
            $result | Should -BeOfType "notion_comment"
            $result[1].rich_text[0].plain_text | Should -Be "Second"
            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $Method -eq "GET" -and $Uri -eq "/comments" -and $QueryParameter.block_id -eq "page-1" -and $QueryParameter.Count -eq 1
            }
        }

        It "Should take a page object from the pipeline" {
            $page = [notion_page]::new()
            $page.id = "page-2"

            $null = $page | Get-NotionComment

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $QueryParameter.block_id -eq "page-2" }
        }
    }

    Context "Parameter set BlockId" {
        It "Should list the comments of a block" {
            $null = Get-NotionComment -BlockId "block-1"

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $Uri -eq "/comments" -and $QueryParameter.block_id -eq "block-1" }
        }

        It "Should take a block object" {
            $block = [notion_paragraph_block]::new("x")
            $block.id = "block-2"

            $null = Get-NotionComment -Block $block

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $QueryParameter.block_id -eq "block-2" }
        }
    }

    Context "Paging" {
        It "Should leave paging to Invoke-NotionApiCall by default" {
            $null = Get-NotionComment -BlockId "block-1"

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                -not $PSBoundParameters.ContainsKey("First") -and -not $PSBoundParameters.ContainsKey("PageSize")
            }
        }

        It "Should pass -First and -PageSize on" {
            $null = Get-NotionComment -BlockId "block-1" -First 5 -PageSize 2

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $First -eq 5 -and $PageSize -eq 2 }
        }

        It "Should refuse a page size above 100" {
            { Get-NotionComment -BlockId "block-1" -PageSize 101 } | Should -Throw
        }
    }

    Context "Parameter set CommentId" {
        It "Should retrieve one comment" {
            Mock -ModuleName $global:moduleName Invoke-NotionApiCall { New-TestCommentResponse -Id "c9" -Text "One" }

            $result = Get-NotionComment -CommentId "c9"

            $result | Should -BeOfType "notion_comment"
            $result.id | Should -Be "c9"
            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $Method -eq "GET" -and $Uri -eq "/comments/c9" }
        }

        It "Should return nothing and pass on the error for a comment that does not exist" {
            Mock -ModuleName $global:moduleName Invoke-NotionApiCall { Write-Error -ErrorRecord (New-TestNotionError -Status 404 -Code "object_not_found") -ErrorAction ($PesterBoundParameters.ErrorAction ?? "Continue") }

            $result = Get-NotionComment -CommentId "missing" -ErrorAction SilentlyContinue -ErrorVariable getError

            $result | Should -BeNullOrEmpty
            "$getError" | Should -BeLike "*404*"
        }
    }

    Context "Empty responses" {
        It "Should return no comment for a page without comments" {
            Mock -ModuleName $global:moduleName Invoke-NotionApiCall { }

            @(Get-NotionComment -PageId "page-1").Count | Should -Be 0
        }

        It "Should require an id" {
            { Get-NotionComment -PageId "" } | Should -Throw
        }
    }
}
