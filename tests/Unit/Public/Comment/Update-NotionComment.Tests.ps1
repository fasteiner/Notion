# FILE: Update-NotionComment.Tests.ps1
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

Describe "Update-NotionComment" {
    BeforeEach {
        Mock -ModuleName $global:moduleName Invoke-NotionApiCall { New-TestCommentResponse -Id "c1" -Text "Changed" }
    }

    It "Should patch the rich text of a comment" {
        $result = Update-NotionComment -CommentId "c1" -RichText "Changed"

        $result | Should -BeOfType "notion_comment"
        $result.rich_text[0].plain_text | Should -Be "Changed"
        Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
            $Method -eq "PATCH" -and $Uri -eq "/comments/c1" -and $Body.rich_text[0].text.content -eq "Changed" -and $Body.Keys.Count -eq 1
        }
    }

    It "Should not send empty values: Notion refuses annotations or href set to null" {
        $null = Update-NotionComment -CommentId "c1" -RichText "Plain"

        Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
            $names = $Body.rich_text[0].PSObject.Properties.Name
            $names -notcontains "annotations" -and $names -notcontains "href"
        }
    }

    It "Should take a comment object from the pipeline" {
        $comment = [notion_comment]::ConvertFromObject((New-TestCommentResponse -Id "c2"))

        $null = $comment | Update-NotionComment -RichText "Changed"

        Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $Uri -eq "/comments/c2" }
    }

    It "Should change nothing with -WhatIf" {
        $result = Update-NotionComment -CommentId "c1" -RichText "Changed" -WhatIf

        $result | Should -BeNullOrEmpty
        Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 0
    }

    It "Should explain a 404: only own comments can be updated" {
        Mock -ModuleName $global:moduleName Invoke-NotionApiCall { Write-Error -ErrorRecord (New-TestNotionError -Status 404 -Code "object_not_found" -Message "Could not find comment with ID: foreign.") -ErrorAction ($PesterBoundParameters.ErrorAction ?? "Continue") }

        $result = Update-NotionComment -CommentId "foreign" -RichText "x" -ErrorAction SilentlyContinue -ErrorVariable updateError

        $result | Should -BeNullOrEmpty
        # -ErrorVariable also collects the silenced error of Invoke-NotionApiCall; the clear one is written once.
        $updateError = @($updateError.Where({ $_.FullyQualifiedErrorId -like "NotionCommentNotFoundOrNotOwned*" }))
        $updateError.Count | Should -Be 1
        $updateError[0].CategoryInfo.Category | Should -Be "ObjectNotFound"
        "$($updateError[0])" | Should -BeLike "*foreign*not created by this integration*only its own comments*"
    }

    It "Should explain a 404 thrown as a terminating error too" {
        Mock -ModuleName $global:moduleName Invoke-NotionApiCall { throw "Response status code does not indicate success: 404 (Not Found)." }

        { Update-NotionComment -CommentId "foreign" -RichText "x" -ErrorAction Stop } | Should -Throw "*created by this integration*"
    }

    It "Should pass on other errors unchanged" {
        Mock -ModuleName $global:moduleName Invoke-NotionApiCall { Write-Error -ErrorRecord (New-TestNotionError -Status 403 -Code "restricted_resource") -ErrorAction ($PesterBoundParameters.ErrorAction ?? "Continue") }

        $null = Update-NotionComment -CommentId "c1" -RichText "x" -ErrorAction SilentlyContinue -ErrorVariable updateError

        "$updateError" | Should -BeLike "*403*"
        "$updateError" | Should -Not -BeLike "*created by this integration*"
    }

    It "Should send a number and a link as Notion expects them" {
        $null = Update-NotionComment -CommentId "c1" -RichText 5, @{ type = "text"; text = @{ content = "site"; link = @{ url = "https://example.com" } } }

        Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
            $Body.rich_text.Count -eq 2 -and $Body.rich_text[0].text.content -eq "5" -and $Body.rich_text[1].text.link.url -eq "https://example.com" -and
            $Body.rich_text[1].PSObject.Properties.Name -notcontains "plain_text"
        }
    }

    It "Should end with an error that names the rich text and patch nothing" {
        $result = Update-NotionComment -CommentId "c1" -RichText @{ type = "nonsense" } -ErrorAction SilentlyContinue -ErrorVariable textError

        $result | Should -BeNullOrEmpty
        # The rich text classes may write their own error first; the command ends with its own.
        $textError[-1].FullyQualifiedErrorId | Should -BeLike "NotionCommentInvalidRichText*"
        Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 0 -Exactly
    }

    It "Should refuse empty rich text" {
        { Update-NotionComment -CommentId "c1" -RichText "" -ErrorAction Stop } | Should -Throw
        Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 0
    }
}
