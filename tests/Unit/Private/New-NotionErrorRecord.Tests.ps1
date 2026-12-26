BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe "New-NotionErrorRecord" {
    It "HTTP <status> has the category <category>" -ForEach @(
        @{ status = 400; category = "InvalidArgument" }
        @{ status = 401; category = "AuthenticationError" }
        @{ status = 403; category = "PermissionDenied" }
        @{ status = 404; category = "ObjectNotFound" }
        @{ status = 409; category = "ResourceBusy" }
        @{ status = 418; category = "InvalidOperation" }
        @{ status = 429; category = "LimitsExceeded" }
        @{ status = 500; category = "ResourceUnavailable" }
        @{ status = 503; category = "ResourceUnavailable" }
        @{ status = 529; category = "ResourceUnavailable" }
    ) {
        $record = InModuleScope Notion -Parameters $_ {
            $content = [pscustomobject]@{ code = "some_code"; message = "Notion explains it."; request_id = "req-1" }
            New-NotionErrorRecord -Method GET -Uri "https://a.b/c" -Response ([pscustomobject]@{ StatusCode = $status; Content = $content; Exception = $null })
        }
        $record.CategoryInfo.Category | Should -Be $category
        $record.FullyQualifiedErrorId | Should -Be "Notion.some_code"
        $record.Exception.Message | Should -Be "Notion answered with HTTP error $status (some_code): Notion explains it."
        $record.TargetObject.RequestId | Should -Be "req-1"
        $record.TargetObject.Uri | Should -Be "https://a.b/c"
    }

    It "Uses the status when the answer has no code" {
        $record = InModuleScope Notion {
            New-NotionErrorRecord -Method GET -Uri "https://a.b/c" -Response ([pscustomobject]@{ StatusCode = 502; Content = "<html>"; Exception = $null })
        }
        $record.FullyQualifiedErrorId | Should -Be "Notion.HTTP502"
        $record.Exception.Message | Should -Be "Notion answered with HTTP error 502."
    }

    It "Reports a lost connection" {
        $record = InModuleScope Notion {
            New-NotionErrorRecord -Method GET -Uri "https://a.b/c" -Response ([pscustomobject]@{ StatusCode = 0; Content = $null; Exception = [System.Exception]::new("No such host.") })
        }
        $record.CategoryInfo.Category | Should -Be "ConnectionError"
        $record.Exception.Message | Should -Match "No such host\."
    }

    It "Names the commands that take one of several data sources, also for a relation" {
        $record = InModuleScope Notion {
            $content = [pscustomobject]@{ code = "validation_error"; message = "x"; additional_data = [pscustomobject]@{ error_type = "multiple_data_sources_for_database"; database_id = "d1"; child_data_source_ids = @("s1", "s2") } }
            New-NotionErrorRecord -Method POST -Uri "https://a.b/c" -Response ([pscustomobject]@{ StatusCode = 400; Content = $content; Exception = $null })
        }
        $record.Exception.Message | Should -BeLike "*s1, s2*New-NotionRelationDatabaseProperty*"
    }

    It "Takes no ids of data sources from a variable of the caller" {
        $global:sourceIds = @("other")
        try
        {
            $record = InModuleScope Notion {
                New-NotionErrorRecord -Method GET -Uri "https://a.b/c" -Response ([pscustomobject]@{ StatusCode = 404; Content = [pscustomobject]@{ code = "object_not_found" }; Exception = $null })
            }
        }
        finally { Remove-Variable -Name sourceIds -Scope Global }
        $record.TargetObject.PSObject.Properties.Name | Should -Not -Contain "DataSourceIds"
    }
}
