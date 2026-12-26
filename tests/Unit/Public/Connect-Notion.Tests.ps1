Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../.." | Convert-Path

    <#
        If the QA tests are run outside of the build script (e.g with Invoke-Pester)
        the parent scope has not set the variable $ProjectName.
    #>
    if (-not $ProjectName)
    {
        # Assuming project folder name is project name.
        $ProjectName = Get-SamplerProjectName -BuildRoot $script:projectPath
    }
    $global:moduleName = $ProjectName
    Set-Alias -Name gitversion -Value dotnet-gitversion
    $script:version = (gitversion /showvariable MajorMinorPatch)

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue

    Import-Module -Name "$script:projectPath/output/module/$ProjectName/$script:version/$ProjectName.psd1" -Force -ErrorAction Stop
}

# No real token and no network: Notion's answer is mocked.
Describe "Connect-Notion" {
    BeforeAll {
        $script:token = ConvertTo-SecureString -String 'not-a-real-token' -AsPlainText -Force
        $script:url = 'https://api.notion.com/v1'
    }

    AfterEach {
        InModuleScope $global:moduleName {
            $script:NotionAPIKey = $script:NotionApiUri = $script:NotionAPIVersion = $null
        }
    }

    Context "When Notion accepts the token" {
        BeforeAll {
            Mock -ModuleName $global:moduleName Write-Host { }
            Mock -ModuleName $global:moduleName Invoke-RestMethod {
                [pscustomobject]@{
                    object   = 'list'
                    results  = @([pscustomobject]@{ object = 'page'; id = 'page-1' })
                    has_more = $false
                }
            }
        }

        It "Should return the URL and the default API version" {
            $result = Connect-Notion -BearerToken $script:token -notionURL $script:url

            $result.url | Should -Be $script:url
            $result.version | Should -Be '2022-06-28'
        }

        It "Should use the default URL when none is given" {
            (Connect-Notion -BearerToken $script:token).url | Should -Be 'https://api.notion.com/v1'
        }

        It "Should send the token and the version given to the search endpoint" {
            $null = Connect-Notion -BearerToken $script:token -notionURL $script:url -APIVersion '2022-02-22'

            Should -Invoke -ModuleName $global:moduleName Invoke-RestMethod -Times 1 -Exactly -ParameterFilter {
                $Uri -eq 'https://api.notion.com/v1/search' -and
                $Method -eq 'POST' -and
                $Headers['Authorization'] -eq 'Bearer not-a-real-token' -and
                $Headers['Notion-Version'] -eq '2022-02-22'
            }
        }

        It "Should keep the connection for the commands that follow" {
            $null = Connect-Notion -BearerToken $script:token -notionURL $script:url

            InModuleScope $global:moduleName {
                $script:NotionApiUri | Should -Be 'https://api.notion.com/v1'
                $script:NotionAPIVersion | Should -Be '2022-06-28'
                $script:NotionAPIKey | Should -BeOfType [securestring]
            }
        }
    }

    Context "When Notion cannot be reached" {
        BeforeAll {
            Mock -ModuleName $global:moduleName Write-Host { }
            Mock -ModuleName $global:moduleName Invoke-RestMethod { throw 'no connection' }
        }

        It "Should say so and keep no connection" {
            $result = Connect-Notion -BearerToken $script:token -ErrorVariable problem -ErrorAction SilentlyContinue

            $result | Should -BeNullOrEmpty
            "$problem" | Should -Match 'Failed to connect to Notion API'
            InModuleScope $global:moduleName { $script:NotionAPIKey | Should -BeNullOrEmpty }
        }
    }

    Context "When the input is wrong" {
        It "Should refuse a token that is no secure string: <Value>" -ForEach @(
            @{ Value = 'plain text' }
            @{ Value = '' }
            @{ Value = $null }
        ) {
            { Connect-Notion -BearerToken $Value } | Should -Throw
        }

        It "Should refuse an API version it does not know" {
            { Connect-Notion -BearerToken $script:token -APIVersion '1999-01-01' } | Should -Throw
        }
    }
}
