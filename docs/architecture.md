# Architecture and conventions (1.0)

This page describes how the module is built and what every change has to follow.

## Layers

| Layer | Folder | Responsibility |
|---|---|---|
| Commands | `source/Public` | Parameters, confirmation, **one** API call, return a class. No manual conversion. |
| Classes | `source/Classes` | Data, reading JSON (`ConvertFromObject`), building requests (`ToRequest`), validation. **No network, no console output.** |
| API call | `Invoke-NotionApiCall` | Parameters, lists and errors. HTTP itself is only in the private `Invoke-NotionHttpRequest`. |

## Classes

- **Lookup by name instead of `switch`.** The type `x_y` belongs to `notion_x_y_block`, `notion_x_y_page_property` or `notion_x_y_database_property`. A type that already ends in `_block`, such as `synced_block`, gets no second ending: `notion_synced_block`. A test makes sure that the lookup also works after a fresh `Import-Module`.
- **Unknown types are kept.** `notion_unsupported_block`, `notion_unsupported_page_property` and `notion_unsupported_database_property` have `type` (`unsupported`), `original_type` (the name Notion uses), `id` and `raw` (the unchanged answer). Known types with content that cannot be read end up there as well. This is for answers of Notion only: a value with an `id` comes from Notion, a value without one is the input of the caller, and wrong input throws.
- **Keep it when reading, refuse it when sending.** An icon or a cover of an unknown type stays in the object. A command that would have to send it writes an error.
- `ConvertFromObject()` may return the object it was given. Do not change it, it belongs to the caller. Work on a new one.
- Reading one value never makes a whole page unreadable, and never returns `$null` for something that exists.
- **Writing leaves unknown parts out**, and the command writes a warning. An unknown database column must never become `null` in a request: `null` deletes the column and its data.
- Empty stays empty: `null` from Notion is `$null`, not `0` and not `""`.
- Use `throw` for invalid input. Do not use `Write-Error` in class methods, it does not reach the caller reliably.
- PowerShell constructors have **no default values**. Write one constructor per number of arguments.
- The text blocks (paragraph, list items, quote, to-do, toggle, callout) share the base class `notion_text_block_structure`.

### Blocks in requests

`notion_block.ToRequest()` returns only `object`, `type` and the field of the type. Children belong into that field (`paragraph.children`), even if they are stored in `children` of the object. Every command that sends blocks uses this method.

Rich text has a `ToRequest()` of its own, which blocks, properties and comments use. A file has one for properties, and `ToIconRequest()` for icons and covers.

What Notion returns but does not accept is left out, and the command names it in a warning. `CanBeCreated()` answers this for a block: child pages, link previews, files and icons that Notion hosts, and a tab block without tabs. Check the content (`-is [notion_hosted_file]`), not a list of block types.

A block that cannot exist without children (table, tab, column list, column) also needs an entry in `Get-NotionBlockChildLimit` and `Get-NotionBlockSizeLimit`.

Notion rejects blocks with `archived`, `id`, `parent`, `created_by` or a top level `children`. It also rejects a link that is a plain string, a top level `title` of a page and an empty string as the end of a date.

### Properties in requests

- A property returns only the field of its type, for example `@{ select = @{ name = 'Open' } }`. An empty value is an explicit `$null`, because that clears the field in Notion.
- `notion_pageproperties` and `notion_databaseproperties` use the name of the column as the key. Read-only types (formula, rollup, created and last edited values, unique id, button) and unknown types are left out.
- `GetSkipped()` returns the names of unknown columns that were left out. The command turns them into a warning.
- Do not send the result through `Remove-NullValuesFromObject`, it would drop the explicit `$null`.
- **Not given is not empty.** `null` or an empty list clears something in Notion: a description, or all options of a select column. A field that the caller did not give is left out of the request.
- Everything is converted before the first request. If one value is wrong, nothing is sent.
- Names of columns are case-sensitive. Use `[hashtable]::new([StringComparer]::Ordinal)`, because `@{}` treats `Title` and `title` as the same.
- Two names that differ only by case do not fit into one PowerShell object. `Invoke-NotionApiCall` then returns the columns as a hashtable, and `.PSObject.Properties` does not show them. Read them through `[notion_databaseproperties]::ConvertFromObject()` or `[notion_pageproperties]::ConvertFromObject()`, never directly.
- Go through a dictionary with `GetEnumerator()` or `get_Keys()`. `.Keys` returns the value of a column with the name `Keys`.
- **A list that Notion has cut off is not sent.** A page answer has at most 25 people, mentions or related pages. Sending them back would remove the others. `CanWrite()` is `$false` then, and `Get-NotionPageProperty` reads all of them.
- Notion's own form without a type is accepted from the caller: `@{ Price = @{ number = 5 } }`, and `@{ text = @{ content = 'Tuscan kale' } }` for rich text. If the content is not clear, throw.

### Dates

There is one class for the start, end and time zone of a date: `notion_date_page_property_structure`. Properties, mentions and filters use it.

- A day (`yyyy-MM-dd`) stays a day.
- A `[datetime]` without a kind is local time. A moment is sent with its offset.
- With `time_zone` there is a time and no offset.
- Text that is no date throws.

### Numbers and dates as text

`[rich_text]::FormatValue()` turns them into text, the same on every computer: `1.5`, `2026-12-26`, `2026-12-26 09:30`. Do not use `ToString()` alone, it depends on the language of the computer.

### Example

```pwsh
class Quote_structure : notion_text_block_structure
{
    Quote_structure() : base() { }
    Quote_structure($RichText, $Color) : base($RichText, $Color) { }
}

class notion_quote_block : notion_block
# https://developers.notion.com/reference/block#quote
{
    [string] $type = 'quote'
    [Quote_structure] $quote = [Quote_structure]::new()

    notion_quote_block() { }
    notion_quote_block($RichText, $Color)
    {
        $this.quote = [Quote_structure]::new($RichText, $Color)
    }

    static [notion_quote_block] ConvertFromObject($Value)
    {
        $block = [notion_quote_block]::new()
        $block.quote.SetTextProperties($Value.quote)   # shared by all text blocks
        return $block
    }
}
```

## Commands

```pwsh
function Remove-NotionPage
{
    <#
    .SYNOPSIS
        Moves a Notion page to the trash.
    .DESCRIPTION
        Moves a page to the trash. Restore-NotionPage brings it back.
    .PARAMETER PageId
        The id of the page.
    .EXAMPLE
        Get-NotionPage -PageId $pageId | Remove-NotionPage

        Moves the page to the trash.
    .OUTPUTS
        notion_page
    .LINK
        https://developers.notion.com/reference/trash-page
    #>
    [Alias('Move-NotionPageToArchive')]
    [CmdletBinding(SupportsShouldProcess, ConfirmImpact = 'High')]
    [OutputType([notion_page])]
    param (
        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('Id')]
        [ValidateNotNullOrEmpty()]
        [string]$PageId
    )

    process
    {
        if (-not $PSCmdlet.ShouldProcess($PageId, 'Move page to trash'))
        {
            return
        }
        $response = Invoke-NotionApiCall -Uri "/pages/$PageId" -Method PATCH -Body @{ in_trash = $true }
        if ($null -eq $response)
        {
            return   # Invoke-NotionApiCall already wrote the error
        }
        [notion_page]::ConvertFromObject($response)
    }
}
```

- Approved verbs, singular nouns with the prefix `Notion`, parameters in PascalCase. An old name stays as an alias.
- `-WhatIf` and `-Confirm` for everything that changes something in Notion. `ConfirmImpact` is `High` for deleting and replacing, `Medium` for changing. Commands that only build an object (`New-Notion…Block`) do not need it.
- Every parameter has an effect. If a value is missing, content is never dropped silently.
- A parameter that narrows a result, such as `-Filter`, refuses an empty value. Otherwise a mistake returns everything, and the next command in the pipeline changes everything.
- `Write-Verbose` instead of `Write-Host`. PSScriptAnalyzer reports nothing.
- If one command needs several requests, return each result right away. After an error in the middle the caller has to know what already exists.
- Blocks are sent through the private `Send-NotionBlockRequest`. It keeps to the limits of a request: 100 blocks in a list, 1,000 blocks, two levels of children and 500 KB. `New-NotionPage` sends the first part together with the page and the rest with `-Rest`.
- A command that changes something and can also delete asks before the deletion with `Confirm-NotionHighImpact`. "Yes to All" counts for the whole pipeline.
- Only `GET` and `POST` read a list to its end. A request that changes something is sent once.
- Complete help. An example has to run: `tests/QA/examples.tests.ps1` runs each one with made-up answers. The code ends at the first empty line, what follows describes it. `$pageId`, `$databaseId` and `$blockId` are set, everything else the example brings itself. Code that only shows a pattern, as in this file, is marked with `pwsh` instead of `powershell` and is not run.

## What commands can rely on: `Invoke-NotionApiCall`

| Promise | Meaning |
|---|---|
| All pages | Without `-First` all entries, with `-First n` exactly the first n. |
| Lists are recognised by `object = list` | A new endpoint needs no change in this file. |
| `-ItemField templates` | Reads all pages of a list that Notion does not mark as one. Without it, the answer comes back as it is. |
| Empty list | Returns nothing. |
| `-QueryParameter @{ filter_properties = 'a', 'b' }` | Arrays are repeated in the query, also for POST. |
| `-Form @{ file = Get-Item … }` | Sends `multipart/form-data`. |
| Text | Is sent as UTF-8, also before PowerShell 7.4. |
| Dates | Come back as the text Notion sent, with the time zone, and not as `[datetime]`. |
| `-Raw` | The whole answer, with the items of all pages in `results`, or in the field of `-ItemField`. Only for answers that have more than the items, such as a page property. |
| `-APIVersion` | For this call only. |
| Incomplete result (`request_status`) | Writes a warning. |
| Failure | `Write-Error` with category, status, code and the text of Notion, returns `$null`. `-ErrorAction Stop` works, also for network errors. |
| Body | The object of the caller is never changed. |

## Errors

- **A command that makes a value for a page ends the script**, unless the error is caught: `$ErrorActionPreference = 'Stop'` and then `throw`, as in `New-NotionRichText`. `ThrowTerminatingError` ends only the innermost statement, and within `if`, `$( )` or a function the value would be `$null`, which clears the field in Notion. Without the preference, `-ErrorAction SilentlyContinue` would ignore the `throw`.
- All others use `ThrowTerminatingError` or `WriteError`. A definition of a database property needs no more than that, because `Update-NotionDatabase` refuses `$null`.

## API version

The module uses `2022-06-28`. Querying databases, search, moving pages, Markdown, comments, custom emojis, `heading_4`, `tab`, `audio`, `link_to_page`, `position` and `notifications` work with it. The data source endpoints need `2025-09-03` or newer. Views answer to the old version as well, but the documentation asks for `2025-09-03`, so their commands send that one.

- Moving a page: the target is a `page_id` or a `data_source_id`. Notion rejects a `database_id`, so `Move-NotionPage` finds the data source of a database.
- A command that needs the data source of a database asks `Resolve-NotionDataSource`. It never picks one of several.
- Markdown: always send `markdown_version = 'v2'`. Do not use `after`, `replace_content_range` or `v1`, they are deprecated.
- Inserting blocks: use `position` (`start`, `end`, `after_block`), not `after`.

## Tests

- **Command:** mock `Invoke-NotionApiCall` and check the address, the method and the **body**. Also test `-WhatIf` (no call), the answer `$null` (no output) and the pipeline.
- **Class:** read JSON, call `ToRequest()`, compare with the expected result. Once filled, once empty. Take the JSON from the Notion documentation.
- Unit tests need no token and no network.
- Shared helper: `tests/Helpers/NotionTest.psm1`. `Import-NotionTestModule` in `BeforeDiscovery` loads the built module; `Start-NotionTestServer` answers for Notion on this machine, so `Get-NotionTestRequest` shows what was really sent. Examples are at the top of the file. JSON from the Notion documentation stands in the test itself, as text for `Add-NotionTestResponse -Body`.
- `tests/QA/documentation.tests.ps1` checks that every public class has a page in `docs/Classes`, with a diagram that shows all of its properties, and every public enum a page in `docs/Enums`. A new class needs its page in the same pull request.
- `tests/QA/conventions.tests.ps1` checks the rules above for every public command: `[OutputType()]`, `-WhatIf` for what changes something, parameters in PascalCase, no `Write-Host`. What is still missing is listed in `tests/QA/known-gaps.psd1`.

```pwsh
It 'sends in_trash and returns the page' {
    InModuleScope Notion {
        Mock Invoke-NotionApiCall { $pageFromFixture }
        $page = Remove-NotionPage -PageId 'abc' -Confirm:$false
        $page | Should -BeOfType 'notion_page'
        Should -Invoke Invoke-NotionApiCall -Times 1 -Exactly -ParameterFilter {
            $Uri -eq '/pages/abc' -and $Method -eq 'PATCH' -and $Body.in_trash -eq $true
        }
    }
}
```
