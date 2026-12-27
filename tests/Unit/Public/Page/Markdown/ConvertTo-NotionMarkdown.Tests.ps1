BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

Describe 'ConvertTo-NotionMarkdown' {
    It 'Should change <Name>' -ForEach @(
        @{ Name = 'code without a language'; Plain = "```````na`n``````"; Notion = "``````txt`na`n``````" }
        @{ Name = 'code with an unknown language'; Plain = "``````what`na`n``````"; Notion = "``````txt`na`n``````" }
        @{ Name = 'code with a short name'; Plain = "~~~py`na`n~~~"; Notion = "~~~python`na`n~~~" }
        @{ Name = 'code with more than a language'; Plain = "``````json title=x`na`n``````"; Notion = "``````json`na`n``````" }
        @{ Name = 'code in a list'; Plain = "- a`n`n  ```````n  b`n  ``````"; Notion = "- a`n`n  ``````txt`n  b`n  ``````" }
        @{ Name = 'code that is indented'; Plain = "a`n`n    b`n      c`n`nd"; Notion = "a`n`n``````txt`nb`n  c`n```````n`nd" }
        @{ Name = 'prices'; Plain = '100 $ and 200 $, $5 and $6'; Notion = '100 \$ and 200 \$, \$5 and \$6' }
        @{ Name = 'a price before a formula'; Plain = '7 $ and $x^2$'; Notion = '7 \$ and $x^2$' }
        @{ Name = 'a price in a table'; Plain = "| a |`n|---|`n| 5 `$ |"; Notion = "| a |`n|---|`n| 5 \`$ |" }
        @{ Name = 'a formula on one line'; Plain = '$$a+b$$'; Notion = "`$`$`na+b`n`$`$" }
        @{ Name = 'a formula with two marks in a text'; Plain = 'a $$b$$ c'; Notion = 'a $b$ c' }
        @{ Name = 'a line break in the file'; Plain = "a`nb **c`nd**"; Notion = 'a b **c d**' }
        @{ Name = 'a line break with spaces'; Plain = "a  `nb"; Notion = 'a<br />b' }
        @{ Name = 'a line break with a backslash'; Plain = "a\`nb"; Notion = 'a<br />b' }
        @{ Name = 'a line break in a list'; Plain = "- a`n  b`n- c"; Notion = "- a b`n- c" }
        @{ Name = 'a line break in quotes'; Plain = "> a`n> b`n> > c`n> > d"; Notion = "> a b`n> > c d" }
        @{ Name = 'underlined headings'; Plain = "a`n===`n`nb`n---"; Notion = "# a`n`n## b" }
        @{ Name = 'an image in a text'; Plain = 'a ![b](https://example.com/c.png) d'; Notion = 'a [b](https://example.com/c.png) d' }
        @{ Name = 'an image in a text without a name'; Plain = 'a ![](https://example.com/c.png)'; Notion = 'a [c.png](https://example.com/c.png)' }
        @{ Name = 'an image that is a link'; Plain = '[![a](https://example.com/b.svg)](https://example.com)'; Notion = '[a](https://example.com)' }
        @{ Name = 'an image as an item'; Plain = '- ![a](https://example.com/b.png)'; Notion = '- [a](https://example.com/b.png)' }
        @{ Name = 'images on lines of their own'; Plain = "![a](https://e.example/a)`n![b](https://e.example/b)"; Notion = "![a](https://e.example/a)`n`n![b](https://e.example/b)" }
        @{ Name = 'a table directly after a text'; Plain = "Text:`n| a | b |`n|---|---|`n| 1 | 2 |"; Notion = "Text:`n`n| a | b |`n|---|---|`n| 1 | 2 |" }
        @{ Name = 'a text between comments'; Plain = '<!-- a --> important <!-- b -->'; Notion = 'important ' }
        @{ Name = 'only definitions of links'; Plain = "[//]: # (note)`n[d]: https://example.com"; Notion = '' }
        @{ Name = 'comments'; Plain = "<!-- a -->`n`nb <!-- c -->d"; Notion = "`n`nb d" }
        @{ Name = 'footnotes'; Plain = "a[^1]`n`n[^1]: Note"; Notion = "a\[^1]`n`n\[^1]: Note" }
        @{ Name = 'footnotes with an address'; Plain = "a[^1]`n`n[^1]: https://example.com"; Notion = "a\[^1]`n`n\[^1]: https://example.com" }
        @{ Name = 'the header of a file'; Plain = "---`ntitle: a`n---`n`nb"; Notion = "``````yaml`ntitle: a`n```````n`n`nb" }
        @{ Name = 'Windows line ends'; Plain = "a`r`n`r`nb"; Notion = "a`n`nb" }
    ) {
        ConvertTo-NotionMarkdown -Markdown $Plain | Should -BeExactly $Notion
        # What has been converted stays as it is
        ConvertTo-NotionMarkdown -Markdown $Notion | Should -BeExactly $Notion
    }

    It 'Should keep the name of an image that is not on the web: <Plain>' -ForEach @(
        @{ Plain = '![My logo](docs/logo.png)'; Notion = 'My logo'; Image = 'docs/logo.png' }
        @{ Plain = 'a ![](../b_c.png) d'; Notion = 'a b\_c.png d'; Image = '../b_c.png' }
        @{ Plain = "![a](x.png)`n![b](https://e.example/b)"; Notion = "a`n`n![b](https://e.example/b)"; Image = 'x.png' }
        @{ Plain = "![a](data:image/png;base64,$('A' * 100))"; Notion = 'a'; Image = "data:image/png;base64,$('A' * 38)..." }
    ) {
        ConvertTo-NotionMarkdown -Markdown $Plain -WarningVariable warnings -WarningAction SilentlyContinue | Should -BeExactly $Notion
        $warnings | Should -HaveCount 1
        "$warnings" | Should -BeLike "*only the name is left of: $Image.*"
    }

    It 'Should leave <Name>' -ForEach @(
        @{ Name = 'an empty text'; Text = '' }
        @{ Name = 'text, lists and tables'; Text = "# a`n`n**b** *c* ~~d~~ [e](https://example.com)`n`n- [ ] f`n  - g`n`n1. h`n`n> i`n`n| j |`n|---:|`n| k\|l |`n`n---" }
        @{ Name = 'formulas'; Text = "`$a_1 * b_2`$`n`n`$`$`nx = 5 `$ `n`n- y`n`$`$" }
        @{ Name = 'dollar signs in code'; Text = "``a `$ b `$```n`n``````powershell`n`$a = `$b`n``````" }
        @{ Name = 'escaped dollar signs'; Text = '5 \$ and 6 \$' }
        @{ Name = 'an image of its own'; Text = "a`n`n![b](https://example.com/c.png)`n`n- d`n`n  ![e](https://example.com/f.png)" }
        @{ Name = 'a line between texts'; Text = "---`n`na`n`n---" }
    ) {
        ConvertTo-NotionMarkdown -Markdown $Text | Should -BeExactly $Text
    }
}

Describe 'Plain Markdown of a page' {
    BeforeEach {
        Mock Invoke-NotionApiCall -ModuleName Notion { [pscustomobject]@{ id = 'p1'; markdown = '<b>a</b> 5\$' } }
    }

    It 'Should read it with -Plain, and Notion''s own without' {
        (Get-NotionPageMarkdown -PageId 'p1' -Plain).markdown | Should -BeExactly '**a** 5\$'
        (Get-NotionPageMarkdown -PageId 'p1').markdown | Should -BeExactly '<b>a</b> 5\$'
    }

    It 'Should write a file that ends with a line' {
        $file = Join-Path -Path $TestDrive -ChildPath 'plain.md'
        Get-NotionPageMarkdown -PageId 'p1' -Plain -OutFile $file

        [System.IO.File]::ReadAllText($file) | Should -BeExactly "**a** 5\`$`n"
    }

    It 'Should send nothing with <Name> when only <Text> is given' -ForEach @(
        foreach ($text in '<!-- to do -->', '[//]: # (note)', '[d]: https://example.com')
        {
            @{ Name = 'Set-NotionPageMarkdown'; Text = $text }
            @{ Name = 'Add-NotionPageMarkdown'; Text = $text }
        }
    ) {
        $file = Join-Path -Path $TestDrive -ChildPath 'comment.md'
        [System.IO.File]::WriteAllText($file, "$Text`n")
        foreach ($given in "-Markdown '$Text'", "-Path '$file'")
        {
            Invoke-NotionTestScript -Code "$Name -PageId p1 $given -Plain -Confirm:`$false" | Should -BeLike '*no text*'
        }
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 0 -Exactly
    }

    It 'Should send nothing with <Name> when the text cannot be converted' -ForEach @(@{ Name = 'Set-NotionPageMarkdown' }, @{ Name = 'Add-NotionPageMarkdown' }) {
        Mock Read-NotionPlainMarkdown -ModuleName Notion { throw 'no parser' }

        Invoke-NotionTestScript -Code "$Name -PageId p1 -Markdown 'a' -Plain -Confirm:`$false" | Should -BeLike '*no parser*'
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 0 -Exactly
    }

    It 'Should not write a file that was not converted' {
        Mock ConvertFrom-NotionMarkdownBlock -ModuleName Notion { throw 'broken' }
        $file = Join-Path -Path $TestDrive -ChildPath 'broken.md'

        Get-NotionPageMarkdown -PageId 'p1' -Plain -OutFile $file -PassThru -ErrorVariable problem -ErrorAction SilentlyContinue | Should -BeNullOrEmpty
        "$problem" | Should -BeLike '*broken*'
        Test-Path -Path $file | Should -BeFalse
    }

    It 'Should convert what <Name> sends' -ForEach @(
        @{ Name = 'Set-NotionPageMarkdown'; Field = 'new_str'; Operation = 'replace_content' }
        @{ Name = 'Add-NotionPageMarkdown'; Field = 'content'; Operation = 'insert_content' }
    ) {
        $file = Join-Path -Path $TestDrive -ChildPath 'in.md'
        [System.IO.File]::WriteAllText($file, "5 `$ and 6 `$")

        $null = & $Name -PageId 'p1' -Path $file -Plain -Confirm:$false
        $null = & $Name -PageId 'p1' -Markdown '5 $ and 6 $' -Plain -Confirm:$false
        $null = & $Name -PageId 'p1' -Markdown '5 $ and 6 $' -Confirm:$false

        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 2 -Exactly -ParameterFilter { $body.$Operation.$Field -ceq '5 \$ and 6 \$' }
        Should -Invoke Invoke-NotionApiCall -ModuleName Notion -Times 1 -Exactly -ParameterFilter { $body.$Operation.$Field -ceq '5 $ and 6 $' }
    }
}
