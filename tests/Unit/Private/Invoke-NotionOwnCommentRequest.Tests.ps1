# FILE: Invoke-NotionOwnCommentRequest.Tests.ps1
Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../.." | Convert-Path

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
    . "$PSScriptRoot/../Public/Comment/Comment.Fixtures.ps1"
}

Describe "Invoke-NotionOwnCommentRequest" {
    BeforeEach {
        Mock -ModuleName $global:moduleName Invoke-NotionApiCall { New-TestCommentResponse -Id "c1" }
    }

    It "Should send the request and return a notion_comment" {
        $result = InModuleScope $global:moduleName {
            Invoke-NotionOwnCommentRequest -CommentId "c1" -Method PATCH -Body @{ rich_text = @() } -Action "update"
        }

        $result | Should -BeOfType "notion_comment"
        Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $Uri -eq "/comments/c1" -and $Method -eq "PATCH" -and $null -ne $Body }
    }

    It "Should send no body when none is given" {
        $null = InModuleScope $global:moduleName { Invoke-NotionOwnCommentRequest -CommentId "c1" -Method DELETE -Action "delete" }

        Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $Method -eq "DELETE" -and -not $PSBoundParameters.ContainsKey("Body") }
    }

    It "Should recognise a 404 by its <Kind>" -ForEach @(
        @{ Kind = "category"; Mock = { Write-Error -ErrorRecord (New-TestNotionError -Status 404 -Code "object_not_found") -ErrorAction ($PesterBoundParameters.ErrorAction ?? "Continue") } }
        @{ Kind = "status in the message"; Mock = { Write-Error "HTTP error 404: Could not find object." -ErrorAction ($PesterBoundParameters.ErrorAction ?? "Continue") } }
        @{ Kind = "terminating error"; Mock = { throw "Response status code does not indicate success: 404 (Not Found)." } }
    ) {
        Mock -ModuleName $global:moduleName Invoke-NotionApiCall $Mock

        # With -ErrorAction Stop the first error written is the one the caller sees.
        $caught = InModuleScope $global:moduleName {
            try { Invoke-NotionOwnCommentRequest -CommentId "c7" -Method DELETE -Action "delete" -ErrorAction Stop } catch { $_ }
        }

        "$caught" | Should -Be "Comment c7 was not found, or it was not created by this integration: Notion lets an integration delete only its own comments."
        $caught.CategoryInfo.Category | Should -Be "ObjectNotFound"
        $caught.FullyQualifiedErrorId | Should -BeLike "NotionCommentNotFoundOrNotOwned*"
    }

    It "Should pass on a terminating error that is not a 404" {
        Mock -ModuleName $global:moduleName Invoke-NotionApiCall { throw "HTTP error 500: internal_server_error" }

        { InModuleScope $global:moduleName { Invoke-NotionOwnCommentRequest -CommentId "c1" -Method DELETE -Action "delete" -ErrorAction Stop } } | Should -Throw "*500*"
    }
}
