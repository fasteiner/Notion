# Moving to version 1.0

Version 1.0 cleans up names and removes commands that never worked. Where possible, the old name stays as an alias.

> **Draft.** This page lists the plan. Each row is confirmed when its change is merged.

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

`New-NotionDatabase` now creates the database in Notion, like `New-NotionPage` does. Before, it only returned an object.

## Removed commands

| Removed | Use instead |
|---|---|
| `New-NotionBlock` | The command of the block type, for example `New-NotionParagraphBlock` |
| `Add-NotionHeaderToBlock` | `New-NotionHeadingBlock` and `Add-NotionBlock` |
| `New-NotionChildPageBlock` | `New-NotionPage` |
| `New-NotionChildDatabaseBlock` | `New-NotionDatabase` |
| `New-NotionLinkPreviewBlock` | Nothing, Notion only returns this block |

## Renamed parameters

Parameters are written in PascalCase, for example `Parent` (`parent_obj`, `parent_database`), `Toggleable` (`is_toggleable`), `HasColumnHeader` (`has_column_header`), `RichText` (`rich_text`) and `ApiUrl` (`notionURL`). The old names stay as aliases.

## Changed behavior

| Before | Now |
|---|---|
| Lists ended after 100 entries. | All entries are returned. Use `-First` to limit them. |
| A failed request returned `$null`, sometimes without an error. | It writes an error. With `-ErrorAction Stop` the command stops. |
| Empty numbers were `0`, empty texts `""`. | Empty values are `$null`. |
| All-day dates became a time in UTC. | They stay a date. |
| Unknown types were lost. | They are returned as `notion_unsupported_…` with the original data. |
| `archived` was sent. | `in_trash` is used. `archived` can still be read. |
