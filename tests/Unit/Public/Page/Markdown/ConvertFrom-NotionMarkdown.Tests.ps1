BeforeDiscovery {
    Import-Module "$PSScriptRoot/../../../../Helpers/NotionTest.psm1" -Force
    Import-NotionTestModule
}

# The left side is what the API returned for such blocks
Describe 'ConvertFrom-NotionMarkdown' {
    It 'Should convert <Name>' -ForEach @(
        @{ Name = 'bold, italic and strikethrough'; Notion = '<b>a</b> <i>b</i> <s>c</s> <i><b>d</b></i>'; Plain = '**a** *b* ~~c~~ ***d***' }
        @{ Name = 'spaces inside the tags'; Notion = '<b>a </b><i> b</i>'; Plain = '**a**  *b*' }
        @{ Name = 'bold within a word'; Notion = '<b>fat</b>ter'; Plain = '**fat**ter' }
        @{ Name = 'bold that Markdown would not read'; Notion = 'x<b>(a)</b>y'; Plain = 'x<b>(a)</b>y' }
        @{ Name = 'two marks side by side'; Notion = '<b>a</b><i>b</i>'; Plain = '**a**<i>b</i>' }
        @{ Name = 'code'; Notion = '<code>a<b & *x*</code>'; Plain = '`a<b & *x*`' }
        @{ Name = 'code with backticks'; Notion = '<code>a`b</code> <code>`c`</code>'; Plain = '``a`b`` `` `c` ``' }
        @{ Name = 'a link'; Notion = '[<b>a</b>](<https://example.com/a_(b)>)'; Plain = '[**a**](<https://example.com/a_(b)>)' }
        @{ Name = 'an address'; Notion = '[https://a.example/c\_d](https://a.example/c_d)'; Plain = '<https://a.example/c_d>' }
        @{ Name = 'a line break'; Notion = 'a<br />b'; Plain = "a\`nb" }
        @{ Name = 'a line break before a dash'; Notion = 'a<br />- b<br />1 c'; Plain = "a\`n\- b\`n1 c" }
        @{ Name = 'a line break at the end'; Notion = 'a<br />'; Plain = 'a' }
        @{ Name = 'a line break in a heading'; Notion = '## a<br />b'; Plain = '## a b' }
        @{ Name = 'escaped characters'; Notion = '5 \* 3, a\_b, \<c>, \{d\}'; Plain = '5 \* 3, a\_b, \<c>, {d}' }
        @{ Name = 'a formula'; Notion = '$a_1 * b$ <b>x</b>'; Plain = '$a_1 * b$ **x**' }
        @{ Name = 'a date'; Notion = '<date start="2026-12-31" end="2027-01-01" start-time="10:00" />'; Plain = '2026-12-31 10:00 - 2027-01-01' }
        @{ Name = 'a page that is mentioned'; Notion = '<mention url="https://app.notion.com/p/1">Page</mention>'; Plain = '[Page](https://app.notion.com/p/1)' }
        @{ Name = 'a person who is mentioned'; Notion = '<mention url="user://1">Ada</mention>'; Plain = 'Ada' }
        @{ Name = 'nested lists'; Notion = "- a`n  - b`n    - c`n- d"; Plain = "- a`n  - b`n    - c`n- d" }
        @{ Name = 'a paragraph in a list'; Notion = "- a`n  <p>`n  b`n  </p>`n- c"; Plain = "- a`n`n  b`n- c" }
        @{ Name = 'to-dos'; Notion = "- [ ] <b>a</b>`n- [x] b"; Plain = "- [ ] **a**`n- [x] b" }
        @{ Name = 'a quote'; Notion = "> a<br />b"; Plain = "> a\`n> b" }
        @{ Name = 'a quote with blocks'; Notion = "<quote>`na`n`n- b`n</quote>"; Plain = "> a`n>`n> - b" }
        @{ Name = 'a callout'; Notion = "<callout icon=`"💡`">`na`n`nb`n</callout>"; Plain = "> 💡 a`n>`n> b" }
        @{ Name = 'a callout that begins with a heading'; Notion = "<callout icon=`"💡`">`n### a`n</callout>"; Plain = "> 💡`n>`n> ### a" }
        @{ Name = 'toggles'; Notion = "<toggle>`na`n`n<toggle>`nb`n`nc`n</toggle>`n</toggle>"; Plain = "- a`n  - b`n`n    c" }
        @{ Name = 'a heading that is a toggle'; Notion = "<toggle heading=`"h3`">`na`n`nb`n</toggle>"; Plain = "### a`n`nb" }
        @{ Name = 'columns'; Notion = "<columns>`n<column ratio=`"50`">`na`n</column>`n<column>`nb`n</column>`n</columns>"; Plain = "a`n`nb" }
        @{ Name = 'a numbered list with tags'; Notion = "<ol>`n<li>`na`n</li>`n<li>`nb`n</li>`n</ol>"; Plain = "1. a`n2. b" }
        @{ Name = 'code blocks'; Notion = "``````txt`na`n<b>`n```````n`n``````python`nb`n``````"; Plain = "```````na`n<b>`n```````n`n``````python`nb`n``````" }
        @{ Name = 'code with a code block in it'; Notion = "````````markdown`n``````js`nin`n```````n````````"; Plain = "````````markdown`n``````js`nin`n```````n````````" }
        @{ Name = 'a tag in code'; Notion = "<quote>`n``````html`n<quote>`n```````n</quote>"; Plain = "> ``````html`n> <quote>`n> ``````" }
        @{ Name = 'a formula of its own'; Notion = "`$`$`nx`n`$`$"; Plain = "`$`$`nx`n`$`$" }
        @{ Name = 'a table'; Notion = "| a | b |`n| --- | --- |`n| <b>c</b><br />d | e\|f |"; Plain = "| a | b |`n| --- | --- |`n| **c**<br>d | e\|f |" }
        @{ Name = 'a table without a header'; Notion = "<table>`n<tr>`n<td>`na`n</td>`n<td></td>`n</tr>`n</table>"; Plain = "|  |  |`n| --- | --- |`n| a |  |" }
        @{ Name = 'a table with a header'; Notion = "<table header-row=`"true`">`n<tr>`n<td>`na`n</td>`n</tr>`n<tr>`n<td>`nb`n</td>`n</tr>`n</table>"; Plain = "| a |`n| --- |`n| b |" }
        @{ Name = 'a bookmark'; Notion = '<bookmark source="https://example.com" />'; Plain = '<https://example.com>' }
        @{ Name = 'a file with a caption'; Notion = "<file source=`"https://example.com/a b.txt`">`nTitle`n</file>"; Plain = '[Title](<https://example.com/a b.txt>)' }
        @{ Name = 'a file that Notion hosts'; Notion = '<file source="https://files.example/x/up_1.txt?X-Amz-Date=1" />'; Plain = '[up\_1.txt](https://files.example/x/up_1.txt?X-Amz-Date=1)' }
        @{ Name = 'a page inside the page'; Notion = "<page url=`"https://app.notion.com/p/1`">`nChild`n</page>"; Plain = '[Child](https://app.notion.com/p/1)' }
        @{ Name = 'an unknown tag'; Notion = "<new-block>`n<b>a</b>`n</new-block>"; Plain = '**a**' }
        @{ Name = 'a tag without an end'; Notion = "<quote>`na <b>b"; Plain = "<quote>`n`na <b>b" }
        @{ Name = 'Windows line ends'; Notion = "a`r`n`r`nb"; Plain = "a`n`nb" }
        @{ Name = 'nothing'; Notion = ''; Plain = '' }
    ) {
        ConvertFrom-NotionMarkdown -Markdown $Notion -WarningVariable warnings | Should -BeExactly $Plain
        $warnings | Should -BeNullOrEmpty
    }

    It 'Should name what is left out: <Expected>' -ForEach @(
        @{ Notion = "<p color=`"red`">`na`n</p>"; Plain = 'a'; Expected = 'colors' }
        @{ Notion = '<span color="red">a</span>'; Plain = 'a'; Expected = 'colors' }
        @{ Notion = '<u>a</u>'; Plain = 'a'; Expected = 'underlines' }
        @{ Notion = "a`n`n<table-of-contents />"; Plain = 'a'; Expected = 'the table of contents' }
        @{ Notion = "a`n`n<unknown url=`"https://example.com`" alt=`"breadcrumb`" />"; Plain = 'a'; Expected = "a block of the type 'breadcrumb'" }
        @{ Notion = "<table header-row=`"true`" header-column=`"true`">`n<tr>`n<td>`na`n</td>`n</tr>`n</table>"; Plain = "| a |`n| --- |"; Expected = 'the header column of a table' }
    ) {
        ConvertFrom-NotionMarkdown -Markdown $Notion -WarningVariable warnings -WarningAction SilentlyContinue | Should -BeExactly $Plain
        $warnings | Should -HaveCount 1
        "$warnings" | Should -BeLike "*Left out: $Expected."
    }

    It 'Should not name the default color' {
        ConvertFrom-NotionMarkdown -Markdown '<span color="default"><code>a</code></span>' -WarningVariable warnings | Should -BeExactly '`a`'
        $warnings | Should -BeNullOrEmpty
    }

    It 'Should take pages from the pipeline' {
        InModuleScope Notion { [notion_page_markdown]::new('p1', '<b>a</b>'), [notion_page_markdown]::new('p2', '<i>b</i>') } |
            ConvertFrom-NotionMarkdown | Should -Be '**a**', '*b*'
    }
}
