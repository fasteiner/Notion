# Questions and answers

## How do I get a token?

See [Get a token](https://github.com/fasteiner/Notion/wiki/SetupOfIntegration).

## How do I connect?

```powershell
$token = Read-Host -Prompt 'Notion token' -AsSecureString
Connect-Notion -BearerToken $token
```

## Where do I find the id of a page or database?

It is the last part of the address, 32 letters and digits:

`https://www.notion.so/My-page-0123456789abcdef0123456789abcdef`

Leave out everything from a `?` on. The id works with and without dashes.

## Notion says "object_not_found", but the page is there

An internal connection only sees pages it was given. Open the page in Notion, then menu **•••** > **Connections** > **Add connection**. A personal access token sees what you see.

## How do I read a page?

```powershell
$pageId = '0123456789abcdef0123456789abcdef'

# Title, properties, icon and address
Get-NotionPage -PageId $pageId

# The content: one object for each block
Get-NotionPageChildren -PageId $pageId

# Also what is inside toggles, lists, columns and tables, in the property "children"
Get-NotionPageChildren -PageId $pageId -Recurse
```

## How do I create a page?

```powershell
Get-NotionPage -PageId $pageId | New-NotionPage -Title 'My new page'
```

## How do I add content to a page?

Create the blocks, then add them:

```powershell
Add-NotionBlock -PageId $pageId -Block @(
    New-NotionHeadingBlock -Level 1 -RichText 'Shopping'
    New-NotionToDoBlock -RichText 'Milk'
    New-NotionToDoBlock -RichText 'Bread' -Checked
)
```

`Get-Command -Module Notion -Name New-Notion*Block` shows all kinds of blocks.

## How do I put a picture or a file on a page?

Upload it, then add a block for it:

```powershell
$file = Send-NotionFile -Path ./report.pdf
New-NotionFileBlock -File $file | Add-NotionBlock -PageId $pageId
```

Add an uploaded file to a page within one hour, otherwise Notion deletes it.

## Can I write Markdown instead of blocks?

Yes:

```powershell
Add-NotionPageMarkdown -PageId $pageId -Markdown "# Shopping`n- [ ] Milk`n- [x] Bread"
```

`Get-NotionPageMarkdown` reads a page as Markdown, `Set-NotionPageMarkdown` replaces its whole content.

## How do I make a page from a Markdown file, and back?

```powershell
Get-NotionPage -PageId $pageId | New-NotionPage -Title 'Read me' | Set-NotionPageMarkdown -Path ./README.md -Plain -Confirm:$false

Get-NotionPageMarkdown -PageId $pageId -OutFile ./page.md -Plain
```

`-Plain` is for Markdown as other programs write and read it. Without it, the commands use Notion's own Markdown, which also holds colors, columns and callouts: take that to change a page and write it back.

A text that went to Notion and back once stays the same from then on. Notion does not keep the alignment of table columns, and makes one list of two that follow each other.

## How do I write a comment?

```powershell
Add-NotionComment -PageId $pageId -RichText 'Please review.'
```

An internal connection needs the capability to insert comments.

## How do I add a row to a database?

A row is a page in the database:

```powershell
Get-NotionDatabase -DatabaseId '0123456789abcdef0123456789abcdef' | New-NotionPage -Title 'New row'
```

## How do I read the rows of a database?

```powershell
$databaseId = '0123456789abcdef0123456789abcdef'

# All rows, sorted by a column
Get-NotionDatabaseEntry -DatabaseId $databaseId -Sort 'Name'

# Only what was edited in the past week
$recent = New-NotionFilter -Timestamp last_edited_time -Operator past_week
Get-NotionDatabaseEntry -DatabaseId $databaseId -Filter $recent
```

Filters can be combined: `New-NotionFilter -And $one, $two`.

To read the rows as a view shows them, with its filter and in its order, use the view. This takes one request for each row:

```powershell
$databaseId = '0123456789abcdef0123456789abcdef'

Get-NotionView -DatabaseId $databaseId | Where-Object name -eq 'Open' | Get-NotionViewEntry -First 20
```

## I only know the title. How do I find the page?

```powershell
Search-Notion 'Meeting notes' -Type Page
```

## How do I get something back that I deleted?

`Remove-NotionPage` and `Remove-NotionDatabase` move to the trash. Bring it back with `Restore-NotionPage` or `Restore-NotionDatabase`. This does not work for comments, for views and for the columns of a database.

## The API can do more than the module. What now?

Call it directly. The answer is what Notion sends:

```powershell
Invoke-NotionApiCall -Uri "/pages/$pageId" -Method GET
```

And please [open an issue](https://github.com/fasteiner/Notion/issues), so that a command can be added.
