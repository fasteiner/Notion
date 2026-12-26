# Notion for PowerShell

Read and write Notion pages, blocks and databases from PowerShell, with typed objects instead of raw JSON.

New here? Start with the [first block in a minute](https://github.com/fasteiner/Notion#your-first-block-in-a-minute).

- [Get a token](https://github.com/fasteiner/Notion/wiki/SetupOfIntegration)
- [Questions and answers](https://github.com/fasteiner/Notion/wiki/Module-FAQ)
- [Moving to version 1.0](https://github.com/fasteiner/Notion/wiki/migration-1.0)
- [Change log](https://github.com/fasteiner/Notion/blob/main/CHANGELOG.md)

The sidebar lists all commands, and the classes and enums.

## Find the right command

| I want to … | Command |
| --- | --- |
| connect | `Connect-Notion` |
| find a page or database | `Search-Notion` |
| read a page | `Get-NotionPage` for title and properties, `Get-NotionPageChildren` for the blocks, `Get-NotionPageMarkdown` for the text |
| create a page, or a row in a database | `New-NotionPage` |
| add content to a page | `New-Notion…Block` for the content, then `Add-NotionBlock`, or `Add-NotionPageMarkdown` |
| upload a file | `Send-NotionFile`, then `New-NotionImageBlock` or `New-NotionFileBlock` |
| read or write comments | `Get-NotionComment`, `Add-NotionComment`, `Update-NotionComment`, `Remove-NotionComment` |
| change or delete one block | `Update-NotionBlock`, `Remove-NotionBlock` |
| change the title or the properties of a page | `Update-NotionPage` |
| create a page from a template | `Get-NotionTemplate`, then `New-NotionPage -Template` |
| move a page below another one | `Move-NotionPage` |
| read the rows of a database | `Get-NotionDatabaseEntry`, with `New-NotionFilter` and `New-NotionSort` |
| see the views of a database, or its rows as a view shows them | `Get-NotionView`, `Get-NotionViewEntry` |
| create, change or delete a view | `New-NotionView`, `Update-NotionView`, `Remove-NotionView` |
| create or change a database | `New-NotionDatabase`, `Update-NotionDatabase` |
| add or remove a column | `New-Notion…DatabaseProperty`, then `Add-NotionDatabaseProperty`; `Remove-NotionDatabaseProperty` |
| delete or bring back | `Remove-NotionPage`, `Restore-NotionPage`, `Remove-NotionDatabase`, `Restore-NotionDatabase` |
| call something the module has no command for | `Invoke-NotionApiCall` |

List them all in the console:

```powershell
Get-Command -Module Notion
Get-Command -Module Notion -Name New-Notion*Block
```

## What the verbs mean

| Verb | What it does |
| --- | --- |
| `Get` | reads from Notion |
| `New` | creates an object in PowerShell. `New-NotionPage`, `New-NotionDatabase`, `New-NotionDataSource` and `New-NotionView` also create it in Notion |
| `Add` | adds something to a page or database in Notion |
| `Send` | uploads a file |
| `Move` | moves a page |
| `Update` | changes something in Notion |
| `Set` | replaces something in Notion as a whole |
| `Remove` | moves something to the trash. Columns of a database, comments and views are deleted for good, `Restore` does not bring them back |
| `Restore` | brings a page, a database or a data source back from the trash |

## How things are nested

A page holds blocks, a block can hold more blocks, and a row of a database is a page itself.

![A page holds blocks, a database holds pages](./Notion%20Elements.png)

## Classes and enums

Notion's answers become PowerShell objects, for example `[notion_page]` or `[notion_heading_1_block]`. You can create them yourself:

```powershell
[notion_paragraph_block]::new('Hello')
[notion_emoji]::new('📄')
```

Enums hold the allowed values, for example the colors:

```powershell
[enum]::GetNames([notion_color])
```

## Something missing or broken?

Please [open an issue](https://github.com/fasteiner/Notion/issues).
