# FILE: Remove-NotionComment.Tests.ps1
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

Describe "Remove-NotionComment" {
    BeforeEach {
        Mock -ModuleName $global:moduleName Invoke-NotionApiCall { New-TestCommentResponse -Id $Uri.Split("/")[-1] }
    }

    It "Should delete a comment by id" {
        $result = Remove-NotionComment -CommentId "c1" -Confirm:$false

        $result | Should -BeOfType "notion_comment"
        $result.id | Should -Be "c1"
        Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $Method -eq "DELETE" -and $Uri -eq "/comments/c1" -and -not $Body }
    }

    It "Should delete comments from the pipeline" {
        $comments = @(
            [notion_comment]::ConvertFromObject((New-TestCommentResponse -Id "c1")),
            [notion_comment]::ConvertFromObject((New-TestCommentResponse -Id "c2"))
        )

        $null = $comments | Remove-NotionComment -Confirm:$false

        Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $Uri -eq "/comments/c1" }
        Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter { $Uri -eq "/comments/c2" }
    }

    It "Should delete nothing with -WhatIf" {
        $result = Remove-NotionComment -CommentId "c1" -WhatIf

        $result | Should -BeNullOrEmpty
        Should -Invoke -ModuleName $global:moduleName Invoke-NotionApiCall -Times 0
    }

    It "Should ask for confirmation by default" {
        $binding = (Get-Command Remove-NotionComment).ScriptBlock.Attributes.Where({ $_ -is [System.Management.Automation.CmdletBindingAttribute] })
        $binding.SupportsShouldProcess | Should -BeTrue
        "$($binding.ConfirmImpact)" | Should -Be "High"
    }

    It "Should explain a 404: only own comments can be deleted" {
        Mock -ModuleName $global:moduleName Invoke-NotionApiCall { Write-Error -ErrorRecord (New-TestNotionError -Status 404 -Code "object_not_found") -ErrorAction ($PesterBoundParameters.ErrorAction ?? "Continue") }

        $result = Remove-NotionComment -CommentId "foreign" -Confirm:$false -ErrorAction SilentlyContinue -ErrorVariable removeError

        $result | Should -BeNullOrEmpty
        # -ErrorVariable also collects the silenced error of Invoke-NotionApiCall; the clear one is written once.
        $removeError = @($removeError.Where({ $_.FullyQualifiedErrorId -like "NotionCommentNotFoundOrNotOwned*" }))
        $removeError.Count | Should -Be 1
        $removeError[0].CategoryInfo.Category | Should -Be "ObjectNotFound"
        "$($removeError[0])" | Should -BeLike "*foreign*not created by this integration*only its own comments*"
    }
}
