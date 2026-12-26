# FILE: Add-NotionComment.Tests.ps1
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

Describe "Add-NotionComment" {
    BeforeEach {
        Mock -ModuleName $global:moduleName Invoke-NotionApiCall { New-TestCommentResponse }
    }

    Context "Parameter set Page" {
        It "Should post a comment with a page parent and a string as rich text" {
            $result = Add-NotionComment -PageId "page-1" -RichText "Hello"

            $result | Should -BeOfType "notion_comment"
            $result.rich_text[0].plain_text | Should -Be "Hello"
            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $Method -eq "POST" -and $Uri -eq "/comments" -and
                $Body.parent.page_id -eq "page-1" -and
                $Body.rich_text[0].text.content -eq "Hello" -and
                -not $Body.Contains("discussion_id")
            }
        }

        It "Should not send local fields like id, created_time or created_by" {
            $null = Add-NotionComment -PageId "page-1" -RichText "Hello"

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                -not $Body.Contains("id") -and -not $Body.Contains("created_time") -and -not $Body.Contains("created_by") -and -not $Body.Contains("object")
            }
        }

        It "Should take a page id from the pipeline as it is" {
            $null = "page-1" | Add-NotionComment -RichText "From pipeline"

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $Body.parent.page_id -eq "page-1"
            }
        }

        It "Should take a page object from the pipeline" {
            $page = [notion_page]::new()
            $page.id = "page-2"

            $null = $page | Add-NotionComment -RichText "From pipeline"

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $Body.parent.page_id -eq "page-2" }
        }
    }

    Context "Parameter set Block" {
        It "Should post a comment with a block parent" {
            $null = Add-NotionComment -BlockId "block-1" -RichText "On a block"

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $Body.parent.block_id -eq "block-1" -and -not $Body.parent.Contains("page_id")
            }
        }

        It "Should send the block id for a block from the pipeline" {
            $block = New-NotionParagraphBlock -RichText "p"
            $block.id = "block-1"
            $null = $block | Add-NotionComment -RichText "x"

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $Body.parent.block_id -eq "block-1" -and -not $Body.parent.page_id
            }
        }

        It "Should take a block object" {
            $block = [notion_paragraph_block]::new("x")
            $block.id = "block-2"

            $null = Add-NotionComment -Block $block -RichText "On a block"

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $Body.parent.block_id -eq "block-2" }
        }
    }

    Context "Parameter set Discussion" {
        It "Should reply to a discussion without a parent" {
            $null = Add-NotionComment -DiscussionId "discussion-1" -RichText "Reply"

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $Body.discussion_id -eq "discussion-1" -and -not $Body.Contains("parent")
            }
        }

        It "Should keep the parameter names of the first draft as aliases" {
            $null = Add-NotionComment -discussion_id "discussion-2" -rich_text "Reply"

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $Body.discussion_id -eq "discussion-2" }
        }
    }

    Context "Parameter set Parent" {
        It "Should accept a notion_parent object" {
            $null = Add-NotionComment -Parent ([notion_block_parent]::new("block-3")) -RichText "x"

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $Body.parent.block_id -eq "block-3" }
        }

        It "Should refuse a parent that cannot carry comments" {
            { Add-NotionComment -Parent ([notion_database_parent]::new("db-1")) -RichText "x" -ErrorAction Stop } | Should -Throw "*page or a block*"
            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 0
        }
    }

    Context "Parameter set Comment" {
        It "Should post a comment object made with New-NotionComment" {
            $comment = New-NotionComment -Parent @{ page_id = "page-4" } -RichText "Prepared"

            $result = $comment | Add-NotionComment

            $result | Should -BeOfType "notion_comment"
            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $Body.parent.page_id -eq "page-4" -and $Body.rich_text[0].text.content -eq "Prepared" -and -not $Body.Contains("id")
            }
        }

        It "Should refuse a comment object with neither parent nor discussion" {
            $comment = [notion_comment]::new()
            $comment.rich_text = [rich_text]::ConvertFromObjects("x")

            { Add-NotionComment -Comment $comment -ErrorAction Stop } | Should -Throw "*parent*discussion*"
            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 0
        }
    }

    Context "Rich text" {
        It "Should keep annotations of rich text objects" {
            $richText = @(
                (New-NotionRichText -Text "Bold" -Annotations (New-NotionRichTextAnnotation -Bold)),
                " and plain"
            )

            $null = Add-NotionComment -PageId "page-1" -RichText $richText

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $Body.rich_text.Count -eq 2 -and $Body.rich_text[0].annotations.bold -eq $true -and $Body.rich_text[1].text.content -eq " and plain"
            }
        }

        It "Should not send empty values: Notion refuses annotations or href set to null" {
            $null = Add-NotionComment -PageId "page-1" -RichText "Plain"

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $names = $Body.rich_text[0].PSObject.Properties.Name
                $names -notcontains "annotations" -and $names -notcontains "href" -and "$($Body.rich_text[0].type)" -eq "text"
            }
        }

        It "Should keep a number in the text" {
            $null = Add-NotionComment -PageId "page-1" -RichText "Open tickets: ", 5

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $Body.rich_text.Count -eq 2 -and $Body.rich_text[1].text.content -eq "5"
            }
        }

        It "Should send a link as Notion expects it" {
            $null = Add-NotionComment -PageId "page-1" -RichText @{ type = "text"; text = @{ content = "site"; link = @{ url = "https://example.com" } } }

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $Body.rich_text[0].type -eq "text" -and $Body.rich_text[0].text.link.url -eq "https://example.com" -and
                $Body.rich_text[0].PSObject.Properties.Name -notcontains "plain_text"
            }
        }

        It "Should split a text over 2,000 characters into pieces Notion accepts" {
            $null = Add-NotionComment -PageId "page-1" -RichText ("x" * 2001)

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $Body.rich_text.Count -eq 2 -and $Body.rich_text[0].text.content.Length -eq 2000 -and $Body.rich_text[1].text.content -eq "x"
            }
        }

        It "Should refuse empty rich text" {
            { Add-NotionComment -PageId "page-1" -RichText "" -ErrorAction Stop } | Should -Throw
            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 0
        }
    }

    Context "Display name and attachments" {
        It "Should send a custom display name" {
            $null = Add-NotionComment -PageId "page-1" -RichText "x" -DisplayName "Build bot"

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $Body.display_name.type -eq "custom" -and $Body.display_name.custom.name -eq "Build bot"
            }
        }

        It "Should send the display name type user or integration" {
            $null = Add-NotionComment -PageId "page-1" -RichText "x" -DisplayNameType "user"

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $Body.display_name.type -eq "user" -and -not $Body.display_name.Contains("custom")
            }
        }

        It "Should refuse the type custom without a name" {
            { Add-NotionComment -PageId "page-1" -RichText "x" -DisplayNameType "custom" -ErrorAction Stop } | Should -Throw "*DisplayName*"
            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 0
        }

        It "Should attach uploaded files by their file upload id" {
            $null = Add-NotionComment -PageId "page-1" -RichText "x" -FileUploadId "f1", "f2"

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
                $Body.attachments.Count -eq 2 -and $Body.attachments[0].type -eq "file_upload" -and $Body.attachments[1].file_upload_id -eq "f2"
            }
        }

        It "Should refuse more than three attachments" {
            { Add-NotionComment -PageId "page-1" -RichText "x" -FileUploadId "f1", "f2", "f3", "f4" } | Should -Throw
        }
    }

    Context "WhatIf" {
        It "Should post nothing with -WhatIf" {
            $result = Add-NotionComment -PageId "page-1" -RichText "x" -WhatIf

            $result | Should -BeNullOrEmpty
            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 0 -Exactly
        }

        It "Should post nothing when WhatIfPreference is set in the session" {
            $global:WhatIfPreference = $true
            try
            {
                $null = Add-NotionComment -PageId "page-1" -RichText "x"
            }
            finally
            {
                $global:WhatIfPreference = $false
            }

            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 0 -Exactly
        }
    }

    Context "Invalid rich text" {
        It "Should end with an error that names the rich text and post nothing" {
            $result = Add-NotionComment -PageId "page-1" -RichText @{ type = "nonsense" } -ErrorAction SilentlyContinue -ErrorVariable textError

            $result | Should -BeNullOrEmpty
            # The rich text classes may write their own error first; the command ends with its own.
            $textError[-1].FullyQualifiedErrorId | Should -BeLike "NotionCommentInvalidRichText*"
            Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 0 -Exactly
        }
    }

    Context "API errors" {
        It "Should return nothing and pass on the error when the API refuses" {
            Mock -ModuleName $global:moduleName Invoke-NotionApiCall { Write-Error -ErrorRecord (New-TestNotionError -Status 403 -Code "restricted_resource") -ErrorAction ($PesterBoundParameters.ErrorAction ?? "Continue") }

            $result = Add-NotionComment -PageId "page-1" -RichText "x" -ErrorAction SilentlyContinue -ErrorVariable apiError

            $result | Should -BeNullOrEmpty
            "$apiError" | Should -BeLike "*403*"
        }
    }
}
