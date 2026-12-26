Import-Module Pester -DisableNameChecking

BeforeDiscovery {
    $script:projectPath = "$($PSScriptRoot)/../../../../.." | Convert-Path
    if (-not $ProjectName)
    {
        $ProjectName = Get-SamplerProjectName -BuildRoot $script:projectPath
    }
    $global:moduleName = $ProjectName
    Set-Alias -Name gitversion -Value dotnet-gitversion
    $script:version = (gitversion /showvariable MajorMinorPatch)
    Remove-Module -Name $global:moduleName -Force -ErrorAction SilentlyContinue
    Import-Module -Name "$script:projectPath/output/module/$ProjectName/$script:version/$ProjectName.psd1" -Force -ErrorAction Stop
}

Describe "New-NotionAudioBlock" {
    BeforeAll {
        # The request as Add-NotionBlockToPage sends it
        function Get-SentBlock
        {
            param ($Block)
            InModuleScope $moduleName -Parameters @{ Block = $Block } {
                $body = @{ children = @($Block) } | Remove-NullValuesFromObject
                (($body | ConvertTo-Json -EnumsAsStrings -Depth 20) | ConvertFrom-Json).children[0]
            }
        }
    }
    It "creates a block with a caption and sends it as the API expects" {
        $block = New-NotionAudioBlock -Url "https://example.com/sample.mp3" -Caption "Interview"
        $block | Should -BeOfType [notion_audio_block]
        $sent = Get-SentBlock $block
        $sent.type | Should -Be "audio"
        $sent.audio.type | Should -Be "external"
        $sent.audio.external.url | Should -Be "https://example.com/sample.mp3"
        $sent.audio.caption[0].text.content | Should -Be "Interview"
    }

    It "needs no caption" {
        $sent = Get-SentBlock (New-NotionAudioBlock "https://example.com/sample.mp3")
        $sent.audio.external.url | Should -Be "https://example.com/sample.mp3"
        $sent.audio.PSObject.Properties.Name | Should -Not -Contain "caption"
    }

    It "takes a file object from the pipeline" {
        $block = [notion_external_file]::new("https://example.com/sample.mp3") | New-NotionAudioBlock
        $block | Should -BeOfType [notion_audio_block]
        $block.audio.external.url | Should -Be "https://example.com/sample.mp3"
    }

    It "refuses an empty URL" {
        { New-NotionAudioBlock -Url "" } | Should -Throw
    }
}
