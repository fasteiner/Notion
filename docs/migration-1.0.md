# Moving to version 1.0

Version 1.0 cleans up names and removes commands that never worked. Where possible, the old name stays as an alias.

The [changelog](https://github.com/fasteiner/Notion/blob/main/CHANGELOG.md) lists what is new. This page only shows what a script may have to change.

## In short

1. Replace the commands under [Removed commands](#removed-commands). They have no alias.
2. Check where your script compares dates or tests for empty values, see [Changed behavior](#changed-behavior). A date is a text now, and a comparison without `[datetime]` is wrong without an error.
3. Try commands that change something with `-WhatIf` first. Deleting asks before it does it, so a script that runs on its own needs `-Confirm:$false`.

A script for version 0.14. It creates a report below a page and moves an old report to the archive:

```pwsh
$oldPageId = "0123456789abcdef0123456789abcdef"
$parent = New-NotionParent -Type "page_id" -Id $pageId
$page = New-NotionPage -parent_obj $parent -title "Report"
Add-NotionBlockToPage -Page $page -Block (New-NotionBlock -paragraph)
Move-NotionPageToArchive -PageId $oldPageId
```

The same for version 1.0:

```powershell
$oldPageId = "0123456789abcdef0123456789abcdef"
$page = Get-NotionPage -PageId $pageId | New-NotionPage -Title "Report"
New-NotionParagraphBlock -RichText "All systems are up." | Add-NotionBlock -Page $page
Remove-NotionPage -PageId $oldPageId
```

## Renamed or merged commands

| Before | Now | Old name |
|---|---|---|
| `Add-NotionBlockToPage` | `Add-NotionBlock` | alias |
| `Move-NotionPageToArchive` | `Remove-NotionPage` | alias |
| `Move-NotionDatabaseToArchive` | `Remove-NotionDatabase` | alias |
| `Update-NotionPageProperty` | `Update-NotionPage` | alias |
| `Edit-NotionDatabase` | `Update-NotionDatabase` | alias |
| `Add-NotionDatabaseToParent` | `New-NotionDatabase` | alias |
| `Add-NotionPageToDatabase` | `New-NotionPage -Parent $database` | alias |

`New-NotionDatabase` now creates the database in Notion, like `New-NotionPage` does. Before, it only returned an object. If your script calls `Add-NotionDatabaseToParent` after it, remove one of the two calls, or you get two databases.

## Removed commands

| Removed | Use instead |
|---|---|
| `New-NotionBlock` | The command of the block type, for example `New-NotionParagraphBlock` |
| `Add-NotionHeaderToBlock`, `Add-NotionHeaderToPage`, `Add-NotionHeadingToBlock`, `Add-NotionHeadingToPage`, which never worked | `New-NotionHeadingBlock` and `Add-NotionBlock` |
| `New-NotionChildPageBlock` | `New-NotionPage` |
| `New-NotionChildDatabaseBlock` | `New-NotionDatabase` |
| `New-NotionLinkPreviewBlock` | Nothing, Notion only returns this block |
| `New-NotionRichText -MarkdownText`, was never finished | `Add-NotionPageMarkdown` |
| `New-NotionDatabasePropertyObject` | `New-NotionDatabaseProperty`, or the command of the type, for example `New-NotionSelectDatabaseProperty` |

## Renamed parameters

Parameters are written in PascalCase, for example `Parent` (`parent_obj`, `parent_database`), `Toggleable` (`is_toggleable`), `HasColumnHeader` (`has_column_header`), `RichText` (`rich_text`) and `ApiUrl` (`notionURL`). The old names stay as aliases.

`-in_trash` and `-archived` of `Update-NotionPageProperty` are the same parameter now, `-InTrash`. Give only one of them.

## Changed behavior

| Before | Now |
|---|---|
| Several values could be given without the names of the parameters, for example `New-NotionHeadingBlock 'Text' 'red' 1`. | Write the names: `New-NotionHeadingBlock 'Text' -Color red -Level 1`. Without a name, only rely on the main value: the text of a block, the parent of `New-NotionPage`, the page id of `Update-NotionPage`. |
| `Get-NotionBlock` returned only the block. | It also reads the blocks inside, with one request for each block that has some. `-MaxDepth 0` returns only the block. |
| Lists ended after 100 entries. | All entries are returned. Use `-First` to limit them, `-PageSize` does not. |
| A failed request returned `$null`, sometimes without an error. | It writes an error. With `-ErrorAction Stop` the command stops. |
| Empty numbers were `0`, empty texts `""`. | Empty values are `$null`. |
| All-day dates became a time in UTC. | They stay a date. |
| Unknown types were lost. | They are returned as `notion_unsupported_…` with the original data. |
| `New-NotionTableRowBlock -CellData @(@($bold, $plain), "c")` created three cells. | It creates two, the first one with two texts. `$null` and `""` are an empty cell, other content that is no text throws. |
| Dates and decimal numbers in a text had the format of the computer. | The text is the same everywhere: `1.5`, `2026-12-26`, `2026-12-26 17:05`. |
| `New-NotionParent` without `-Type`, or without `-Id` for a page, database or block, returned a parent that Notion refused, or failed. | It is an error. Only `workspace` needs no ID. |
| `New-NotionTableBlock` sent rows with different numbers of cells. | It refuses them, because Notion refuses such a table. |
| `Update-NotionPageProperty` never asked. | `Update-NotionPage` asks before it moves a page to the trash. Use `-Confirm:$false` in scripts. |
| The help of `Edit-NotionDatabase` said that `$null` as a definition removes the property. | It is an error, because `$null` often comes from a command that failed. Remove a property with `Remove-NotionDatabaseProperty -DatabaseId $id -Property "Price"`. |
| `ConvertTo-NotionObject` ignored what it did not know. | Unknown answers of Notion are kept as `notion_unsupported_object`, everything else throws. |
| `Connect-Notion` and `Disconnect-Notion` wrote to the console. | They write to the verbose stream. |
| `archived` was sent. | `in_trash` is used. `archived` can still be read. |
| `Invoke-NotionApiCall` returned dates as local `[datetime]`. | They are the text that Notion sent, with the time zone. Convert a date before you compare or calculate: `[datetime]$page.created_time -lt (Get-Date).AddDays(-90)`. Without that, PowerShell compares texts, and the result is wrong without an error. |
| `Add-NotionDatabaseProperty` failed. | It adds columns, and refuses a name that the database already has. |
| `Get-NotionPageProperty` returned one object for each part. | It returns one complete property, and for a rollup its result. |

In a property of a page, `$null` still clears the value, because that is how Notion does it. So check a value that can be empty before you send it. This includes a command within `if`, `$( )` or a function whose parameter PowerShell refuses, such as `rich_text = if ($done) { New-NotionRichTextMention -PageId $empty }`: you see the error, but the field is cleared. With `$ErrorActionPreference = 'Stop'` the script ends there.

## Changed classes

Only important for scripts that use the classes directly.

| Before | Now |
|---|---|
| `$block.children` after `addChild()` was a hashtable. | It is a `notion_block`, in the field of the type if there is one, for example `$block.paragraph.children`. |
| `created_by` and `last_edited_by` of a block were empty users. | They are `$null` if Notion does not return them. |
| A new block had the current time in `created_time` and `last_edited_time`. | Both are empty until Notion sends them. |
| `[notion_block]::ConvertFromObject()` took input that is not a block, or has an unknown type and no id. | It throws. |
| `$block.quote`, `to_do`, `toggle` and the list items of a new block were `$null`. | They are empty objects, ready for text and children. |
| `$block.callout.icon` was a `[notion_emoji]`. | It is a `[notion_icon]`: an emoji, a file or an external image. |
| `column_list` was an array, `column` a hashtable. | Both are objects with a list `children`. |
| `[notion_block]::new($children)` made a block without a type. | It is gone. Create the block with its command and `-Children`, or call `addChildren()`. |
| The link of a rich text was a string. | It is an object with `url`. |
| The type of an icon was a `[notion_icon_type]`. | It is a string. The enum is gone. |
| `[notion_icon]::Create($null, $null)` returned `$null`. | It throws. |
| An unknown code language threw. | It is kept when a block is read. Creating a block still checks it. |
| The code language kept its spelling. | It is lower case, for example `powershell`. |
| `$person.person_email` was always empty. | The address is in `$person.person.email`. |
| Users were always `notion_user`. | People are `notion_people_user`, bots `notion_bot_user`. |
| An empty date was an object with an empty `start`. | `date` is `$null`. |
| The date of a formula, a rollup or a verification was a text or `[datetime]`. | It is an object with `start`, `end` and `time_zone`. |
| `$rollup.array` held raw objects. | It holds page properties. |
| `$database.properties['Total'].rollup` was empty. | It is the definition: `relation_property_name`, `rollup_property_name` and `function`. |
| The `type` of a property was an enum. | It is a text. `$property.type -eq 'title'` still works. |
| Wrong input for a property wrote an error and was sent partly. | It throws, or the command writes an error, and nothing is sent. |
| An option without a color had the color `default`. | `color` is `$null`, and Notion keeps the color. |
| The options in the definition of a database were `notion_select`, `notion_multi_select_item` or `notion_status`. | They are `notion_select_option`, `notion_multi_select_option` or `notion_status_option`, with a `description`. They are derived from the old classes, so `-is [notion_select]` still works, a comparison of the exact name does not. |
| An option without a name and an ID was accepted. | It throws. |
| The date of a mention had `[DateTime]` for `start` and `end`. | It is the same object as in a date property, with text. |
| `[rich_text]::ConvertFromObject()` returned `$null` for an object without a type. | It recognises a text, a mention or an equation by its content, and throws if the content is not clear. |
| `[rich_text]::ConvertFromMarkdown()` created text that Notion refused. | It is removed. The commands with `Markdown` in their name let Notion read Markdown. |
| `[notion_unfurl_attribute]` and three more classes for link previews. | They are removed, no command used them. |
| `$comment.parent` of a `notion_comment` was the raw object, `rich_text` a single rich text. | `parent` is a `notion_parent` (page or block, `$null` for a reply), `rich_text` a list of rich texts. |
