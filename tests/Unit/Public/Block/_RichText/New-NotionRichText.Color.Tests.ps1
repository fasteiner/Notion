<#
    A text with a color that does not exist must end the statement around it: $null would clear a property of a page.
    Within if, $( ) or a function, and with a variable, the text is still $null. The migration guide says so.
    Pester hides this error, so each case runs with Invoke-NotionTestScript.
#>
BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'Rich text with a color that does not exist' {
    BeforeAll { Start-NotionTestServer }
    AfterAll { Stop-NotionTestServer }
    BeforeEach {
        Clear-NotionTestServer
        Add-NotionTestResponse -Body @{ object = 'page'; id = 'p1'; parent = @{ type = 'page_id'; page_id = 'p0' }; properties = @{} }
    }

    It 'Should not clear a property: <Text>' -ForEach @(
        @{ Text = 'New-NotionRichText -Text A -Annotations @{ color = "grey" }' }
        @{ Text = 'New-NotionRichText -Expression "1" -Annotations @{ color = "grey" }' }
        @{ Text = 'New-NotionRichText -Text A -Annotations grey' }
        @{ Text = 'New-NotionRichTextText -Text A -Annotations @{ color = "grey" }' }
        @{ Text = 'New-NotionRichTextEquation -Expression "1" -Annotations @{ color = "grey" }' }
        @{ Text = 'New-NotionRichTextMention -PageId p2 -Annotations @{ color = "grey" }' }
        @{ Text = 'New-NotionRichText -Text A -Annotations (New-NotionRichTextAnnotation -Annotations @{ color = "grey" })' }
        @{ Text = 'New-NotionRichText -Text A -Annotations (New-NotionRichTextAnnotation -Color grey)' }
    ) {
        $failure = Invoke-NotionTestScript "Update-NotionPage -PageId p1 -Properties @{ Note = @{ type = 'rich_text'; rich_text = $Text } }"

        Get-NotionTestRequest | Should -BeNullOrEmpty
        "$failure" | Should -Match 'grey'
    }

    It 'Should not clear a property when errors are ignored: <Text>' -ForEach @(
        @{ Text = 'New-NotionRichText -Text A -Annotations @{ color = "grey" } -ErrorAction SilentlyContinue' }
        @{ Text = 'New-NotionRichText -Expression "1" -Annotations @{ color = "grey" } -ErrorAction SilentlyContinue' }
        @{ Text = 'New-NotionRichTextText -Text A -Annotations @{ color = "grey" } -ErrorAction SilentlyContinue' }
        @{ Text = 'New-NotionRichTextEquation -Expression "1" -Annotations @{ color = "grey" } -ErrorAction SilentlyContinue' }
        @{ Text = 'New-NotionRichTextMention -PageId p2 -Annotations @{ color = "grey" } -ErrorAction SilentlyContinue' }
        @{ Text = 'New-NotionRichText -Text A -Annotations (New-NotionRichTextAnnotation -Annotations @{ color = "grey" } -ErrorAction SilentlyContinue)' }
    ) {
        $null = Invoke-NotionTestScript "Update-NotionPage -PageId p1 -Properties @{ Note = @{ type = 'rich_text'; rich_text = $Text } }"

        Get-NotionTestRequest | Should -BeNullOrEmpty
    }

    It 'Should take a color in any case: <Given>' -ForEach @(
        @{ Given = 'Red'; Sent = 'red' }
        @{ Given = 'BLUE_background'; Sent = 'blue_background' }
        @{ Given = 'default'; Sent = 'default' }
    ) {
        "$((New-NotionRichText -Text 'A' -Annotations @{ color = $Given }).annotations.color)" | Should -BeExactly $Sent
    }

    It 'Should take annotations that are null' {
        (New-NotionRichText -Text 'A' -Annotations $null).plain_text | Should -Be 'A'
        (New-NotionRichText -Expression '1' -Annotations $null).equation.expression | Should -Be '1'
    }

    It 'Should name the colors there are' {
        { New-NotionRichText -Text 'A' -Annotations @{ color = 'grey' } } | Should -Throw "*'grey'*gray*"
    }
}
