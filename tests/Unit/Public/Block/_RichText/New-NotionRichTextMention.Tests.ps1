# FILE: _RichText/New-NotionRichTextEquation.Tests.ps1
Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../../../.." | Convert-Path

    if (-not $ProjectName)
    {
        $ProjectName = Get-SamplerProjectName -BuildRoot $script:projectPath
    }
    Write-Debug "ProjectName: $ProjectName"
    $global:moduleName = $ProjectName
    Set-Alias -Name gitversion -Value dotnet-gitversion
    $script:version = (gitversion /showvariable MajorMinorPatch)

    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue

    $mut = Import-Module -Name "$script:projectPath/output/module/$ProjectName/$script:version/$ProjectName.psd1" -Force -ErrorAction Stop -PassThru
}

Describe "New-NotionRichTextMention" {
    BeforeAll {
        # The mention inside a paragraph, as it is sent
        function Get-Sent
        {
            param ($Mention)
            InModuleScope $moduleName -Parameters @{ Mention = $Mention } {
                $block = New-NotionParagraphBlock -RichText $Mention
                $sent = $block.paragraph | Remove-NullValuesFromObject | ConvertTo-Json -Depth 20 -EnumsAsStrings
                ($sent | ConvertFrom-Json -AsHashtable).rich_text[0]
            }
        }
    }

    It "mentions with <Parameter>" -ForEach @(
        @{ Parameter = "UserId"; Type = "user" }
        @{ Parameter = "PageId"; Type = "page" }
        @{ Parameter = "DatabaseId"; Type = "database" }
    ) {
        $arguments = @{ $Parameter = "11111111-1111-4111-8111-111111111111" }
        $mention = New-NotionRichTextMention @arguments
        $mention | Should -BeOfType [rich_text_mention]
        $sent = Get-Sent $mention
        $sent.type | Should -Be "mention"
        $sent.mention.type | Should -Be $Type
        $sent.mention.$Type.id | Should -Be "11111111-1111-4111-8111-111111111111"
    }

    It "mentions a day" {
        $sent = Get-Sent (New-NotionRichTextMention -Date "2026-12-26")
        $sent.mention.type | Should -Be "date"
        $sent.mention.date.start | Should -Be "2026-12-26"
        $sent.mention.date.Keys | Should -Not -Contain "end"
        $sent.mention.date.Keys | Should -Not -Contain "time_zone"
    }

    It "mentions a period in a time zone, without an offset, because Notion refuses both together" {
        $sent = Get-Sent (New-NotionRichTextMention -Date ([datetime]"2026-12-26T10:00") -EndDate ([datetime]::new(2026, 12, 27, 0, 0, 0, [System.DateTimeKind]::Local)) -TimeZone "Europe/Vienna")
        $sent.mention.date.time_zone | Should -Be "Europe/Vienna"
        # Compared as text: ConvertFrom-Json turns timestamps into DateTime
        $mention = New-NotionRichTextMention -Date ([datetime]"2026-12-26T10:00") -EndDate ([datetime]::new(2026, 12, 27, 0, 0, 0, [System.DateTimeKind]::Local)) -TimeZone "Europe/Vienna"
        $mention.mention.date.start | Should -Be "2026-12-26T10:00:00"
        $mention.mention.date.end | Should -Be "2026-12-27T00:00:00"
    }

    It "keeps the annotations" {
        $mention = New-NotionRichTextMention -PageId "1" -Annotations (New-NotionRichTextAnnotation -Bold)
        (Get-Sent $mention).annotations.bold | Should -BeTrue
    }

    It "mentions every page from the pipeline" {
        $mentions = [PSCustomObject]@{ id = "1" }, [PSCustomObject]@{ id = "2" } | New-NotionRichTextMention
        $mentions.mention.page.id | Should -Be @("1", "2")
    }

    It "mentions a <Object> from the pipeline as a <Object>" -ForEach @(
        @{ Object = "page" }
        @{ Object = "database" }
        @{ Object = "user" }
    ) {
        $mention = [PSCustomObject]@{ object = $Object; id = "1" } | New-NotionRichTextMention
        $mention.mention.type | Should -Be $Object
        $mention.mention.$Object.id | Should -Be "1"
    }

    It "refuses two targets at once" {
        { New-NotionRichTextMention -PageId "1" -UserId "2" } | Should -Throw
    }
}
