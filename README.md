<p align="center">
  <img src="assets/TSNotion_mini.png" alt="Logo of the Notion module" width="130"/>
</p>

# Notion for PowerShell

Read and write [Notion](https://www.notion.com) pages, blocks and databases from PowerShell, with typed objects instead of raw JSON.

[![PowerShell Gallery Version](https://img.shields.io/powershellgallery/v/Notion?label=PSGallery%20Version)](https://www.powershellgallery.com/packages/Notion/)
[![PowerShell Gallery Downloads](https://img.shields.io/powershellgallery/dt/Notion?label=Downloads)](https://www.powershellgallery.com/packages/Notion/)
![Platform](https://img.shields.io/badge/Platform-Windows|Linux|MacOS-blue)
[![GitHub Issues](https://img.shields.io/github/issues/fasteiner/Notion?label=Issues)](https://github.com/fasteiner/Notion/issues)

## What you can do with it

- **Write** reports, tables, to-dos and code to a page, as blocks or as Markdown
- **Query** a database with filters and sorts, and search the workspace
- **Create** pages and databases, and add rows to a database
- **Upload** files, and read and write comments
- **Change, move, delete and restore** what is already there

## Your first block in a minute

You need PowerShell 7.0 or higher on Windows, Linux or macOS.

**1. Install the module**

```powershell
Install-PSResource -Name Notion
# or, with the older PowerShellGet 2.x:
Install-Module -Name Notion
```

**2. Get a token**

Open [Personal access tokens](https://www.notion.so/developers/tokens) in Notion, select **New token** with the capability **Notion API**, and copy it. For automations that belong to a team, use an internal connection instead: [Get a token](https://github.com/fasteiner/Notion/wiki/SetupOfIntegration).

**3. Connect and write**

```powershell
$token = Read-Host -Prompt 'Notion token' -AsSecureString
Connect-Notion -BearerToken $token

# The page id is the last part of the page's address:
# https://www.notion.so/My-page-0123456789abcdef0123456789abcdef
$pageId = '0123456789abcdef0123456789abcdef'

Add-NotionBlock -PageId $pageId -Block (New-NotionParagraphBlock -RichText 'Hello from PowerShell')
```

Open the page: the new paragraph is at the end.

## Examples

**A report with a table**

```powershell
New-NotionHeadingBlock -Level 2 -RichText "Largest processes on $(Get-Date -Format 'yyyy-MM-dd')" |
    Add-NotionBlock -PageId $pageId

Get-Process | Sort-Object -Property WS -Descending | Select-Object -First 5 -Property Name, Id |
    New-NotionTableBlock | Add-NotionBlock -PageId $pageId
```

**The open tasks of a database**

```powershell
$open = New-NotionFilter -Property 'Done' -Type checkbox -Operator equals -Value $false
Get-NotionDatabaseEntry -DatabaseId $databaseId -Filter $open -Sort 'Due' -First 10
```

**A new page, or a new row**

```powershell
Get-NotionPage -PageId $pageId | New-NotionPage -Title 'Server inventory' -Icon (New-NotionEmoji -Emoji '📄')

Get-NotionDatabase -DatabaseId $databaseId | New-NotionPage -Title 'New row'
```

**A page as Markdown, and back**

```powershell
(Get-NotionPageMarkdown -PageId $pageId).markdown

Add-NotionPageMarkdown -PageId $pageId -Markdown "## Notes`n- written by a script"
```

**A picture and a comment**

```powershell
$file = Send-NotionFile -Path ./photos/house.png
New-NotionImageBlock -File $file | Add-NotionBlock -PageId $pageId

Add-NotionComment -PageId $pageId -RichText 'The new picture is at the end.'
```

**Try it first**

Commands that change something in Notion know `-WhatIf`, and deleting asks before it does it:

```powershell
Remove-NotionPage -PageId $pageId -WhatIf
```

## Built on classes

Pages, blocks, databases and their properties are PowerShell classes: `[notion_page]`, `[notion_paragraph_block]`, `[notion_database]` and many more. The commands return these objects, so tab completion shows what is in them.

You can also build objects directly:

```powershell
$block = [notion_paragraph_block]::new('Built from a class')
```

## Documentation

- [Wiki](https://github.com/fasteiner/Notion/wiki): all commands and classes
- [Questions and answers](https://github.com/fasteiner/Notion/wiki/Module-FAQ)
- [Moving to version 1.0](https://github.com/fasteiner/Notion/wiki/migration-1.0)
- [Change log](https://github.com/fasteiner/Notion/blob/main/CHANGELOG.md)
- In the console: `Get-Help Add-NotionBlock -Examples`

## Missing something?

The module does not cover the whole Notion API yet. Please [open an issue](https://github.com/fasteiner/Notion/issues) for what you miss or what does not work. If you want to help, read [Contributing](https://github.com/fasteiner/Notion/blob/main/CONTRIBUTING.md).

## License

[MIT](https://github.com/fasteiner/Notion/blob/main/LICENSE)
