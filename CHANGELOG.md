# Changelog for Notion

The format is based on and uses the types of changes according to [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

**A fix that can change a script:** `Update-NotionBlock` with a block object leaves alone what was not given: the color, the
check mark, the caption, the language and so on. Before, they went back to their default without a hint. To set them back, say
so: `New-NotionParagraphBlock -Color default`, or `New-NotionToDoBlock -Checked:$false` to reset a checklist. For an object
that was made from a table, use `-BlockId` and `-Properties`. (#164)

### Added

- **Plain Markdown** (#191): `Get-NotionPageMarkdown -Plain` returns Markdown that other programs read, `**bold**` instead of
  `<b>bold</b>`, and a warning names what it cannot hold. `Set-NotionPageMarkdown -Plain` and `Add-NotionPageMarkdown -Plain`
  take such Markdown: "100 $ and 200 $" stays a text, and code without a language stays plain text. `ConvertFrom-NotionMarkdown`
  and `ConvertTo-NotionMarkdown` do the same without a page.
- Documentation: a page for every public class, among them the new blocks, filters, options and file uploads. A test
  makes sure that a class has its page and that the diagram shows all properties.
- **Views of a database** (#90): `Get-NotionView`, `New-NotionView`, `Update-NotionView` and `Remove-NotionView`, and
  `Get-NotionViewEntry` for the entries as a view shows them, with its filter and in its order.
- **Data sources:** the classes `notion_data_source` and `notion_data_source_parent`. `ConvertTo-NotionObject` returns them
  instead of an unsupported object (#81)
- `Get-NotionDataSource` reads a data source with its columns, or all data sources of a database. `New-NotionPage` creates
  pages in a data source, `New-NotionParent` takes the type `data_source_id` (#81)
- `Get-NotionDatabaseEntry -DataSourceId` queries a data source. `Move-NotionPage` moves pages into a database
  (`-DatabaseId`) or a data source (`-DataSourceId`) (#81)
- The error for a database with several data sources names their ids and the command that reads them. Relations keep the data
  source they lead to. A raw answer or saved JSON with both ids sends the `database_id`, as before (#81)
- **Templates:** `Get-NotionTemplate` lists the templates of a data source or database. `New-NotionPage -Template` creates a
  page from one, `Update-NotionPage -Template` applies one to a page. Notion fills in the content in the background (#85)
- `Invoke-NotionApiCall -ItemField` reads all pages of a list whose items are not in `results`, such as `templates`.
- `New-NotionDataSource` adds a data source to a database and asks first, because this cannot be undone.
  `Update-NotionDataSource` changes title, icon and columns, `Remove-NotionDataSource` moves it to the trash and
  `Restore-NotionDataSource` brings it back (#81)
- `New-NotionRelationDatabaseProperty` has `-DataSourceId` for a relation to one data source of a database (#81)
- `Remove-NotionDatabaseProperty -DataSourceId` removes columns of a data source.
- `New-NotionPlaceDatabaseProperty`, and the type `place` in `New-NotionDatabaseProperty`.
- `-PropertyDescription` in `New-NotionDatabaseProperty` and `Add-NotionDatabaseProperty`: the description that Notion
  shows at a column.
- Options of select, multi-select and status properties: `-Description` and, for a status, `-Group` in
  `New-NotionSelectDatabaseProperty`, `New-NotionMultiSelectDatabaseProperty`, `New-NotionStatusDatabaseProperty` and
  `New-NotionDatabaseProperty`. More than 1000 options, which Notion refuses, are an error right away.
- **Nested blocks:** `Get-NotionPageChildren` and `Get-NotionBlockChildren` read what is inside the blocks as well: all of it
  with `-Recurse`, or as many levels as `-MaxDepth` says. `Get-NotionBlock` takes blocks, pages and IDs from the pipeline (#17)
- **Without notifications:** `New-NotionPage` and `Update-NotionPage` have `-Silent`, as `Add-NotionBlock` does (#93)

### Changed

- `Get-NotionCustomEmoji -Name` writes an error for a name that does not exist. Before, it returned nothing.
  Use `-ErrorAction SilentlyContinue` to test for a name.
- The help says where an empty value clears something: icon, cover, page properties, the text of a block, and the filter, the
  sort orders and the quick filters of a view. It also says how to check a value that comes from another command.
- An error in the properties of a page or a database names the property, and shows how to write a value without a type.
- The release notes in the PowerShell Gallery begin with a link to the complete ones on GitHub, and end after a whole line. (#164)
- `Update-NotionBlock` says why a block object cannot be sent, for example because its text is missing, instead of returning
  a long message of the API. (#164)
- A field that does not exist, next to a right one, is ignored with a warning instead of silently, for example
  `date = @{ start = '2026-01-01'; finish = '2026-02-01' }`. This goes for blocks, page properties and database properties. (#164)
- The error for a block whose content is only a text, such as `paragraph = 'Hello'`, shows how to write it.
- A bookmark, an embed or an equation with its content in a wrong field, and an entry of `people` or `relation` without an id,
  are an error that names the fields. (#164)

### Fixed

- A number property without a format, `number = @{}`, gets the format `number`. (#164)
- `Get-NotionBlockChildren | Add-NotionBlock` leaves out only the tables, columns and tabs whose content was not read, with a
  warning. Before, Notion refused all blocks. (#164)
- `New-NotionPage` takes tables with 100 rows and more, and blocks inside each other on more than three levels. (#164)
- `ConvertTo-NotionObject` returns the result of a rollup from the whole answer to a page property
  (`Invoke-NotionApiCall -Raw`). Before, it returned the related pages, or nothing. `Get-NotionPageProperty` was right already.

**Version 1.0.** New: query a database with filters and sorts, search, comments, page content as Markdown, file uploads,
a command for every type of database property, and more block types. Lists are complete, errors can be handled, and what
Notion returns is kept, even if the module does not know its type.

**Before you update:** some names, return values and checks have changed. Old command and parameter names still work where
that was possible. [Moving to version 1.0](https://github.com/fasteiner/Notion/blob/main/docs/migration-1.0.md) shows what a
script may have to change.

### Changed

**Breaking, commands:**

- `Invoke-NotionApiCall` and all commands that use it:
  - Lists are complete. Before, a list ended after 100 items without a hint. Use `-First` for fewer; `-PageSize` alone does
    not limit the result any more. An empty list returns nothing.
  - A request that fails writes one error with a category, an error id (for example `Notion.object_not_found`) and Notion's
    explanation. `-ErrorAction Stop` with `try` and `catch` works. Before, a lost connection was silent.
  - Dates are the text that Notion sent, with their time zone, not a local `DateTime`.
  - `-Uri` is mandatory. A full address has to belong to the connected API and use https, except on the same computer.
- `New-NotionDatabase` creates the database in Notion. Before, it only returned an object. `Add-NotionDatabaseToParent` is
  an alias of it.
- `Add-NotionPageToDatabase` is an alias of `New-NotionPage` and needs a parent. If a value cannot be used, `New-NotionPage`
  writes the error `InvalidPage` and creates nothing. Before, it created an incomplete page.
- New names, the old ones are aliases: `Add-NotionBlock` (`Add-NotionBlockToPage`), `Update-NotionPage`
  (`Update-NotionPageProperty`), `Remove-NotionPage` (`Move-NotionPageToArchive`), `Update-NotionDatabase`
  (`Edit-NotionDatabase`) and `Remove-NotionDatabase` (`Move-NotionDatabaseToArchive`).
- `Update-NotionPage` asks before it moves a page to the trash. Use `-Confirm:$false` in scripts.
  `Restore-NotionPage` does not ask any more.
- `Update-NotionDatabase` never removes a property. A definition that is `$null` is the error `PropertyIsNull` and nothing is
  changed, because `$null` often comes from a command that failed. Use `Remove-NotionDatabaseProperty`, which asks first.
- `Update-NotionPage`: only `-PageId` can be given without its name. `$null` removes the icon or the cover, an empty text
  clears the title.
- `Get-NotionPageProperty` returns a title, text, relation or people as one complete property, not one object for each
  part. For a rollup it returns the result, not the related pages.
- `ConvertTo-NotionObject` throws for a value that is no Notion object, and for an error answer of Notion.
- `New-NotionParent` needs `-Type`, and `-Id` for every type except `workspace`.
- `New-NotionTableRowBlock`: an array inside `-CellData` is one cell with several texts, not several cells. `$null` and an
  empty text are an empty cell. Content that is no text throws instead of being dropped.
- `New-NotionTableBlock` refuses rows with different numbers of cells, because Notion refuses such a table.
- `New-NotionRichText`: the first parameter without a name is the text, not the annotations. In the block commands only
  the text, the address or the file can be given without a name, for paragraphs and to-dos also the color.
- `Connect-Notion` and `Disconnect-Notion` write their message to the verbose stream, not to the console.

**Breaking, values and classes:**

- An empty number, date, select, status, text or formula result is `$null`. Before, it was `0`, `""`, an empty object or an
  error.
- A day without a time stays a day (`2026-09-15`), and a time keeps its offset. Before, both were converted to UTC. The dates
  of formulas, rollups, verifications and mentions are objects with `start`, `end` and `time_zone`. Text that is no date
  is refused.
- Blocks, properties and files that the module does not know: a block or property from Notion is kept as
  `notion_unsupported_block`, `notion_unsupported_page_property` or `notion_unsupported_database_property`. A file of an
  unknown type throws.
- Wrong input throws in the classes of blocks, pages, properties, rich text and icons. Before, it wrote an error, was dropped
  or was sent.
- `[rich_text]::ConvertFromObject()` throws for an unknown type, and for an object without a type whose content is not
  clear.
- Users are `notion_people_user` or `notion_bot_user`. The mail address is in `person.email`, what Notion tells about a bot
  in `bot`.
- The `type` of properties and icons is a text, no longer an enum. `notion_icon_type` is gone.
- The options in the definition of a database are `notion_select_option`, `notion_multi_select_option` and
  `notion_status_option`, derived from the old classes. Their `color` is `$null` when it was not given, and Notion keeps the
  color it has.
- `rollup` in the definition of a database is the definition: relation, property and function. The entries of a rollup array
  on a page are page properties.
- `created_by`, `last_edited_by`, `created_time` and `last_edited_time` of a block stay empty when Notion did not send them.
- `addChild()` stores a `notion_block`, not a hashtable. `[notion_block]::new()` takes no list of children any more, use
  `addChildren()`. New quotes, to-dos, toggles and list items have an empty content object, not `$null`.
- `column_list` and `column` are objects with a list `children`, and `text.link` is an object with a `url`, as in the API.
- Template mentions are created from `today`, `now` or `me` only.

**Not breaking:**

- Page, database and block commands take objects and IDs from the pipeline.
- Parameters are written in PascalCase, and the text of a block is always `-RichText`. The old names are aliases.
- `New-NotionPage` takes a page, a database or a parent object as `-Parent`, and has `-WhatIf` and `-Confirm`.
- `New-NotionDatabase` has `-Description`, `-Icon`, `-Cover` and `-IsInline`; `Update-NotionDatabase` has `-Icon`, `-Cover`,
  `-IsInline` and `-InTrash`.
- `Update-NotionPage` locks pages (`-IsLocked`) and erases their content (`-EraseContent`).
- `Get-NotionBlock` returns the children of a block down to `-MaxDepth`. The content of child pages is not read.
- Requests that Notion slows down are sent again up to five times, after the time Notion asks for. `GET` requests are also
  repeated after a server error. A request without an answer ends after 90 seconds, sending a file after 15 minutes.
- `Connect-Notion` works for a workspace that has not shared a page with the integration yet, and says why a connection
  fails. `-ApiUrl` is the new name of `-notionURL`, the old one is an alias. White space around the key is removed.
- The log file has one line for each request, without its content.
- The text of numbers and dates does not depend on the language of the computer: `1.5`, `2026-12-26`, `2026-12-26 17:05`.
- Select, multi-select and status properties take up to 1,000 options (before: 100).
- Code blocks store the language in lower case, as the API requires it.
- The text blocks (paragraph, quote, to-do, toggle, callout and both list items) share the class
  `notion_text_block_structure`. The classes of blocks and properties are found by the name of their type.
- `[notion_annotation]::new()` accepts names, for example `@("bold", "code")`.
- **Publishing:** the module goes to the PowerShell Gallery only after build and tests are green on Linux, Windows and macOS,
  and exactly the package that was built is published. The wiki is updated by a release from `main` only, no longer by a
  prerelease from `Dev`.
- **Documentation:** README, start page of the wiki, questions and answers, the guide to a token and `about_Notion` are new:
  a first block in a minute, examples that run, and personal access tokens.
- **Build:** GitHub Actions and build modules are pinned to fixed versions.
- **Tests:** no Notion token is needed any more, a local web server answers for the API. Every example in the help, the
  README, the wiki and `docs` is run.

### Removed

- **Breaking:** `New-NotionBlock`. Use the command of the block type, for example `New-NotionParagraphBlock`.
- **Breaking:** `Add-NotionHeaderToBlock`, which never worked. Use `New-NotionHeadingBlock` and `Add-NotionBlock`.
- **Breaking:** `New-NotionChildPageBlock`, `New-NotionChildDatabaseBlock` and `New-NotionLinkPreviewBlock`. The API cannot
  create these blocks.
- **Breaking:** `New-NotionDatabasePropertyObject`, which was empty. Use `New-NotionDatabaseProperty`.
- **Breaking:** `New-NotionRichText -MarkdownText`, which was never implemented, and `[rich_text]::ConvertFromMarkdown()`,
  which created text the API rejects.
- **Breaking:** the four `notion_…unfurl_attribute` classes, `Create()` of `notion_table_block`, and `ToJson()` of
  `rich_text_mention` and `rich_text_mention_database`. Nothing used them, or they always failed.
- The unused Active Directory parameters of the internal log function.

### Added

- **License:** the module is under the [MIT license](https://github.com/fasteiner/Notion/blob/main/LICENSE) now.
- **Query a database:** `Get-NotionDatabaseEntry` with `-Filter`, `-Sort`, `-Property` and `-First`. `New-NotionFilter` and
  `New-NotionSort` create filters and sorts; a hashtable in the format of the API works too. An empty filter is refused,
  because it would return everything (#82)
- **Search:** `Search-Notion` finds pages and databases by title. An empty text is refused (#43)
- **Comments:** `Get-NotionComment` lists the comments of a page or block, or returns one. `Add-NotionComment` adds a comment
  or a reply, also with files or another author name. `New-NotionComment` builds a comment locally. `Update-NotionComment`
  and `Remove-NotionComment` change and delete comments of the same integration (#16)
- **Markdown:** `Get-NotionPageMarkdown` reads the content of a page, also into a file. `Add-NotionPageMarkdown` inserts,
  `Update-NotionPageMarkdown` replaces a text and `Set-NotionPageMarkdown` replaces the whole content (#84)
- **Files:** `Send-NotionFile` uploads a local file, large ones in parts, for a block, a file property, an icon or a cover.
  `Get-NotionFileUpload` shows the uploads (#86, #60)
- **Database properties:** `New-NotionDatabaseProperty` and one command for each type, for example
  `New-NotionSelectDatabaseProperty` (#75)
- `Move-NotionPage` moves a page below another page (#83)
- `Get-NotionCustomEmoji` lists the custom emojis of the workspace, `New-NotionIcon` creates an icon from Notion's own set.
- `New-NotionRichTextMention` mentions a person, a page, a database or a date in a text.
- Block types `audio`, `heading_4`, `tab` and `link_to_page` with `New-NotionAudioBlock`, `New-NotionTab`,
  `New-NotionTabBlock` and `New-NotionLinkToPageBlock`; `New-NotionHeadingBlock` accepts level 4. Custom blocks and meeting
  notes can be read.
- `Add-NotionBlock` inserts blocks at the start (`-Position Start`) or after a block (`-After`), into a page or a block, and
  without notifications (`-Silent`).
- The commands that create blocks accept `-Children` where a block can have children. `New-NotionSyncedBlock` creates a copy
  with `-SyncedFrom`, `New-NotionColumnBlock` has `-WidthRatio`, `New-NotionNumberedListItemBlock` has `-Color`, and the icon
  of a callout can be the URL of an image.
- `New-NotionTableBlock` creates a table from any objects: `Get-Process | Select-Object Name, Id | New-NotionTableBlock`.
- Property types `button`, `place` and `verification` in databases, `button` and `place` on pages. `location` and
  `last_visited_time` can be read.
- Database properties and their options have a `description`. Status properties have `default_option`, and their options tell
  the `group`. It is kept when the property is copied to another database; a warning names the options whose group Notion
  does not take. New number formats: `bitcoin`, `nigerian_naira`, `pakistani_rupee` and `vietnamese_dong`.
- Numbered list items tell the start and the format of their list (read only).
- Custom emojis and Notion's own icons are kept when a page or database is read, also as mentions in a text. An unknown icon
  is a `notion_unsupported_icon`, an unknown mention a `rich_text_mention_unsupported`.
- Properties and rich text are taken in the form of the Notion examples, without a type: `@{ Price = @{ number = 5 } }` and
  `@{ text = @{ content = 'Tuscan kale' } }`.
- `ToRequest()` of blocks, properties, rich text and files returns what the API accepts. `GetSkipped()` names the properties
  that are left out, because sending them would lose something: unknown types, relations with more than 25 pages, 25 or
  more people or mentions, verifications by somebody.
- `addChild()` and `addChildren()` work on every block class.
- `Invoke-NotionApiCall` has `-QueryParameter`, `-Form` and `-Raw`, and warns when Notion ends a list early.
- Documentation of the architecture and conventions, and a guide for moving to version 1.0.

### Fixed

- A property definition that fails, such as `New-NotionDatabaseProperty -Type formula` with an empty formula, never removes the
  property any more. Before, a script without `try` went on with `$null`, and `Update-NotionDatabase -Confirm:$false` removed
  the property with its values. An option without a name ends the command, not only this option.
- `Set-NotionPageMarkdown` emptied the page when the file or the text had only spaces and line breaks. That is an error now,
  use `-Clear` to empty a page. With a missing or empty file, `Set-NotionPageMarkdown` and `Add-NotionPageMarkdown` sent a
  broken request, which Notion refused; they send nothing now.
- A color that does not exist in a rich text, such as `grey`, is an error that ends the script unless it is caught, as a wrong date in
  a mention does. Before, the text was lost, and a property of a page was cleared. Upper and lower case of a color do not matter.
- **Adding blocks:** `Add-NotionBlock`, `New-NotionPage` and `Update-NotionBlock` failed, because read-only fields were sent.
  Blocks that Notion does not accept are left out with a warning. `Add-NotionBlock` keeps to the limits of a request and
  sends more in several requests; if one fails, an error says what was added.
- A block with an unknown type, a code block in one of 18 missing languages, or a mention of a date no longer makes a whole
  page unreadable.
- A page value, a rich text, a block or a database property whose content is in a field with a wrong name is an error, for
  example `@{ type = "number"; value = 5 }`. Nothing is sent, so what is in Notion stays. `$null` under the right name still
  clears a value.
- `Update-NotionBlock` keeps the text of a block and fails when the given object has no `rich_text`, for example only
  `checked` of a to-do.
- Text from a CSV file can be the value of a page: `True` and `False` for a checkbox, `1.5` for a number, and an empty text
  clears a number. Any other text, such as `1,5`, is an error, and nothing is sent.
- `Update-NotionBlock` works for image, video, PDF and file blocks, and clears a caption that was emptied. Image, PDF and video
  blocks and callout icons with a file that has a name can be sent.
- Children, missing colors and callout icons are no longer lost when text blocks are read.
- Content that was lost when a block was created: the text of callouts and code blocks without color, icon or language, a file
  given with `-File`, numbers and dates as text, and the color blue of a paragraph. Bulleted list items without a color,
  columns with children, links in a text and annotations without a color did not work.
- Texts with more than 2,000 characters are split, also in titles and table cells.
- **Tables:** rows are read with their content. A cell with several texts stays one cell, empty cells keep their place, and
  every value stays in its column, also with `-HasRowHeader`. A cell can hold rich text in the form of the API, also without a
  type, and values of every kind, for example `Get-Module | Select-Object Name, Version | New-NotionTableBlock`.
- Reading an image, video, PDF or file with a caption no longer warns that JSON is truncated, and `-Verbose` no longer shows
  the address of files.
- Mentions keep their target, text and link. A property with a mention that Notion does not accept back is left out with a
  warning instead of stopping the request.
- `New-NotionPage` works below a page again. Before, it created an empty page there.
- `Update-NotionPage` sends the title as a property, and `-InTrash $false` brings a page back.
- `Remove-NotionDatabase` moves the database to the trash. Before, it did nothing.
- `Update-NotionDatabase` sends only what was given. A property that cannot be converted stops the command.
- `Add-NotionDatabaseProperty` and `Remove-NotionDatabaseProperty` work, take databases from the pipeline and have `-WhatIf`.
  A property that exists is not overwritten.
- `Get-NotionPageProperty` returns an empty property as such, and accepts names.
- Pages with an empty select or status, a title of several pieces, a date formula or a verification can be read, and so can
  pages without properties.
- Properties named `Count` or `Keys`, and names that differ in upper and lower case only, are no longer lost.
- People properties keep people, bots and groups. Rollup numbers are not rounded. The definition of a rollup in a database
  is read (#53). A new multi-select option gets no invented id.
- The database commands return nothing after a failed request, not an empty database. A partial page or database gets no
  invented time.
- `ConvertTo-NotionObject` loses nothing: an answer that has no class or cannot be read is a `notion_unsupported_object`.
- Comments can be read with parent, author, all parts of the text, attachments and the shown name.
- `New-NotionFile` accepts `-Url` together with `-Caption` and `-ExpiryTime`.
- `[notion_page]::new()` with a title or with properties, `[notion_relation_database_property]::new()` and a relation from
  page ids work.
- `Invoke-NotionApiCall`: `-APIVersion` applies to its own call only, umlauts and emojis are sent correctly before PowerShell
  7.4, the body and the `$Error` list of the caller are not changed.
- The module can be imported while another copy of it is loaded.
- **Wiki:** links between the pages work in the wiki and in the repository (#57).
- The changelog workflow passes its token under the name the build task reads, and leaves prereleases alone.

## [0.13.0] - 2025-09-25

### Added

- **tests/Unit/Public/Block/Bookmark/New-NotionBookmarkBlock.Tests.ps1**  
  Introduced unit tests for `New-NotionBookmarkBlock`, covering default and captioned bookmark creation.

- **tests/Unit/Public/Block/Breadcrumb/New-NotionBreadcrumbBlock.Tests.ps1**  
  Added unit tests validating default behavior of breadcrumb block creation.

- **tests/Unit/Public/Block/BulletedListItem/New-NotionBulletedListItemBlock.Tests.ps1**  
  Introduced tests to verify text content and color for bulleted list items.

- **tests/Unit/Public/Block/ChildDatabase/New-NotionChildDatabaseBlock.Tests.ps1**  
  Added validation for empty and titled child database block generation.

- **tests/Unit/Public/Block/ChildDatabase/ChildPage/New-NotionChildPageBlock.Tests.ps1**  
  Implemented tests for verifying empty and titled child page block creation.

- **tests/Unit/Public/Block/Code/New-NotionCodeBlock.Tests.ps1**  
  Introduced unit tests for code block creation with various combinations of text, caption, and language.

- **tests/Unit/Public/Block/Column/New-NotionColumnBlock.Tests.ps1**,  
  **tests/Unit/Public/Block/ColumnList/New-NotionColumnListBlock.Tests.ps1**  
  Added tests for verifying the default behavior of column and column list block generation.

- **tests/Unit/Public/Block/Divider/New-NotionDividerBlock.Tests.ps1**  
  Added validation for divider block construction.

- **tests/Unit/Public/Block/Embed/New-NotionEmbedBlock.Tests.ps1**  
  Added extensive test coverage for URL and caption handling in embed blocks.

- **tests/Unit/Public/Block/Equation/New-NotionEquationBlock.Tests.ps1**  
  Added unit tests verifying LaTeX expression parsing in equation blocks.

- **tests/Unit/Public/Block/File/New-NotionFileBlock.Tests.ps1**  
  Introduced tests for external, hosted, and file-object-based file block creation, including expiry handling.

- **tests/Unit/Public/Block/Heading/New-NotionHeadingBlock.Tests.ps1**  
  Renamed and relocated test under a structured directory.

- **tests/Unit/Public/Block/Image/New-NotionImageBlock.Tests.ps1**  
  Added support for image block testing from `notion_file` objects.

- **tests/Unit/Public/Block/LinkPreview/New-NotionLinkPreviewBlock.Tests.ps1**  
  Added test confirming that `link_preview` blocks cannot be manually created.

- **tests/Unit/Public/Block/NumberedListItem/New-NotionNumberedListItemBlock.Tests.ps1**  
  Added tests to verify rich text rendering in numbered list items.

- **tests/Unit/Public/Block/Paragraph/New-NotionParagraphBlock.Tests.ps1**  
  Implemented tests for default and colored paragraph content.

- **tests/Unit/Public/Block/Pdf/New-NotionPdfBlock.Tests.ps1**  
  Renamed and moved PDF block tests into structured folder.

- **tests/Unit/Public/Block/Quote/New-NotionQuoteBlock.Tests.ps1**  
  Added validation for quote blocks with content and color options.

- **tests/Unit/Public/Block/Synced/New-NotionSyncedBlock.Tests.ps1**  
  Added coverage for synced block creation.

- **tests/Unit/Public/Block/Table/New-NotionTableBlock.Tests.ps1**  
  Rewritten and expanded validation for table blocks, including headers, error handling, and hashtable inputs.

- **tests/Unit/Public/Block/TableOfContents/New-NotionTableOfContentsBlock.Tests.ps1**  
  Introduced default and color-specific table of contents creation tests.

- **tests/Unit/Public/Block/TableRow/New-NotionTableRowBlock.Tests.ps1**  
  Added tests verifying creation of table rows from flat cell content arrays.

- **tests/Unit/Public/Block/ToDo/New-NotionToDoBlock.Tests.ps1**  
  Extensive tests covering plain, checked, and color-variant to-do block creation.

- **tests/Unit/Public/Block/Toggle/New-NotionToggleBlock.Tests.ps1**  
  Implemented tests for toggle blocks including rich text and color validation.

- **tests/Unit/Public/Block/Video/New-NotionVideoBlock.Tests.ps1**  
  Renamed and organized video block tests into structured location.

- **tests/Unit/Public/Block/New-NotionBlock.Tests.ps1**  
  Added meta tests covering dynamic creation of multiple block types using `New-NotionBlock`.

- **tests/Unit/Public/Block/\_RichText/New-NotionRichText.Tests.ps1**  
  Comprehensive unit tests for rich text construction across multiple parameter sets.

- **tests/Unit/Public/Block/\_RichText/New-NotionRichTextAnnotation.Tests.ps1**  
  Added focused testing for annotation creation via object and flag-based inputs.

### Changed

- **source/Classes/Block/RichText/01_Rich_Text.ps1**  
  Minor formatting improvement to spacing in `switch` block for content type routing.

- **source/Classes/Block/RichText/02_Rich_Text_Annotation.ps1**  
  Improved readability, added verbose logging, and corrected default handling in `ConvertFromObject`.

- **source/Classes/Block/RichText/Type/01_Rich_text_text.ps1**  
  Introduced verbose output and ensured `plain_text` is assigned from the underlying text structure.

- **source/Classes/Block/RichText/Type/03_Rich_text_equation.ps1**  
  Implemented full support for `ConvertFromObject` logic and commented out unused `ToJson()` method stub.

- **source/Classes/03_File/03_external_file.ps1**,  **source/Classes/Block/23.1_File_block.ps1**  
  Added `Write-Verbose` diagnostic logging for constructor calls.

### Fixed

- **source/Classes/Block/05_Bookmark.ps1**  
  Refactored `bookmark_structure` constructor to unify input parsing and ensure consistent caption/url handling.

- **source/Classes/Block/11_Code.ps1**  
  Fixed incorrect assignment of caption text to rich text; reordered constructor logic for correctness.

- **source/Classes/Block/30_Table_Of_Contents.ps1**  
  Ensured `color` property is always initialized to a valid default.

- **source/Classes/Block/27.2_TableRow.ps1**  
  Corrected debug output to reference actual dynamic cell count instead of fixed index.

- **tests/Unit/Classes/Block/05_Bookmark.tests.ps1**  
  Removed redundant assertion and corrected expected structure for caption verification.

- **tests/Unit/Classes/Block/11_Code.tests.ps1**  
  Corrected assertion expecting incorrect text in the caption field.

- **tests/Unit/Classes/Block/30_Table_Of_Contents.tests.ps1**  
  Updated type expectation to match new default structure initialization.

- **tests/Unit/Classes/Database/DatabaseProperties/09_dp_formula.Tests.ps1**  
  Adjusted tests to validate exception behavior when formula input is missing or malformed.

- **All test files:**  
  Applied `-DisableNameChecking` to all `Import-Module Pester` statements to suppress Pester warnings and improve compatibility.

## [0.12.0] - 2025-08-23

### Added

- **`.github/copilot-instructions.md`**

  - Introduced internal documentation to guide GitHub Copilot in understanding the Notion PowerShell module:
    - Describes project structure, coding and testing conventions.
    - Covers class hierarchy, type usage, PowerShell best practices, and module loading order.
    - Includes inline code examples and module-specific conventions for cmdlets, parameters, and testing.

- **`.markdownlint.json`**
  - Disabled line length checking as this is unnecessary for this project.

- **`source/Private/Remove-DefaultPropertyNames.ps1`**

  - Added utility function `Remove-DefaultPropertyNames` to filter out common .NET object property names, used during property conversion processes for cleaner hashtable parsing.

- **`source/Public/Database/Add-NotionDatabaseToParent.ps1`**
  - Introduced new cmdlet `Add-NotionDatabaseToParent`, wrapping the database creation API call in a reusable function.
  - Accepts parameters for `parent_obj`, `title`, and `properties`, returning a strongly-typed `notion_database` object.
  - Implements detailed parameter validation and integrates with `New-NotionDatabase` and object converters for simplified database creation logic.
- **`source/Classes/02_Page/PageProperties/01_pp.ps1`**
  - Enhanced `ConvertFromObject` method in `notion_pageproperties` to handle both hashtables and custom objects, using `Remove-DefaultPropertyNames` for cleaner property filtering.
- **`source/Classes/Database/DatabaseProperties/01_dp.ps1`**
  - Re-implemented `ConvertFromObject` method in `notion_databaseproperties` to support input validation and dynamic property extraction, aligning with improvements in `notion_pageproperties`.
- **`source/Public/zz1_Type_Accelerator.ps1`**
  - **Complete Type Accelerator Reorganization**: Added comprehensive type accelerators for all Database and Page Property classes, organized into clear sections:
    - **DatabaseProperties Section**: Added all database property classes (`notion_*_database_property`) and related classes (`DatabasePropertiesBase`, relation hierarchy, `notion_status_group`)
    - **PageProperties Section**: Added all page property classes (`notion_*_page_property`) and related classes (`PagePropertiesBase`, `notion_pageproperties`)
    - **Structure Cleanup**: Removed internal `*_structure` classes to keep type accelerators focused on main classes
    - **Proper Organization**: Moved misplaced classes (`notion_unique_id`, `notion_verification`) to appropriate sections
    - **Alphabetical Ordering**: All classes within sections are alphabetically sorted for better maintainability
- **Unit Tests**
  - Introduced `New-NotionDatabase.Tests.ps1` with Pester tests to validate the `New-NotionDatabase` function:
    - Ensures `-parent_obj` is mandatory.
    - Verifies creation with string titles and rich_text title objects.
    - Supports pre-converted `notion_databaseproperties`.
    - Confirms default values (archived, in_trash, is_inline) are unset.
  - Added `notion_database.Class.Tests.ps1` with Pester unit tests for the notion_database class, covering constructors, ConvertFromObject, default values, nested object conversions, and edge cases.
  - **Comprehensive Database Properties Test Suite**: Added complete Pester test coverage for all Database Property classes with extensive German inline comments:
    - **Database Property Tests**: Added individual Pester unit tests for all simple database property types (e.g., checkbox, created_by, created_time, date, email, files, formula, last_edited_by, last_edited_time, people, phone_number, rich_text, title, url). Each test file includes:
      - Constructor, property, and `ConvertFromObject` tests.
      - Inheritance validation from `DatabasePropertiesBase`.
      - Edge case coverage including nulls, type checks, and validation errors.
      - Consistent test structure and German inline documentation for clarity and maintainability.
    - **Complex Property Tests**: `12_dp_multi_select.Tests.ps1` (with options management and 100-item limit validation), `13_dp_number.Tests.ps1` (with format type support), `16_dp_relation.Tests.ps1` (with inheritance hierarchy for single/dual relations), `18_dp_rollup.Tests.ps1` (with fallback mechanisms), `19_dp_select.Tests.ps1` (with options management), `20_dp_status.Tests.ps1` (with groups and options), `23_dp_unique_id.Tests.ps1` (with prefix handling)
      - Each test file includes: Constructor Tests, Property Tests, ConvertFromObject Tests, Inheritance Tests from `DatabasePropertiesBase`
      - Comprehensive edge case handling: null values, empty arrays, type validation, parameter limits, and error conditions
      - All tests follow consistent structure with detailed German documentation for maintainability

### Changed

- **`source/Classes/Block/08_Callout.ps1`**

  - Refactored constructor of `callout_structure` to accept rich text object(s) directly, replacing single string handling with `rich_text::ConvertFromObjects`, enhancing flexibility and correctness.

- **`source/Classes/Database/01_database.ps1`**

  - Reordered parameters in constructors of `notion_database` to place `parent` before `title` for consistent and intuitive usage.
  - Adjusted `ConvertFromObject` logic to correctly transform `title` and `description` fields using `foreach` with clearer formatting.

- **`source/Public/Database/New-NotionDatabase.ps1`**

  - Simplified rich text conversion for the `title` parameter using `rich_text::ConvertFromObjects`.
  - Refactored function to directly return a new `notion_database` object instead of manually building a body and invoking the API call, reducing redundancy and centralizing object construction logic.
  - Updated documentation to clarify parameter usage.

- **`source/Public/Database/Add-NotionPageToDatabase.ps1`**

  - Minor formatting and parameter declaration updates to align with standard PowerShell conventions.

- **`source/Public/Invoke-NotionApiCall.ps1`**

  - Unified casing for `param` and `process` keywords for consistency.
  - Updated format specifiers from `-F` to lowercase `-f`, aligning with PowerShell formatting best practices.
  - Cleaned up spacing and streamlined control flow for pagination logic in API call processing.

- **`source/Classes/00_General/17_notion_rollup.ps1`**

  - Added `Create` factory method to instantiate rollup subclasses based on rollup type (`array`, `date`, `number`, etc.), improving usability and maintainability.

- **`source/Classes/00_General/19_notion_select.ps1`**

  - Extended constructor overloads in `notion_select` to accept color and name parameters.
  - Improved object initialization with default color assignment.

- **`source/Classes/00_General/20_notion_status.ps1`**

  - Added default constructor for `notion_status`.
  - Enhanced overloaded constructors to default missing parameters and reduce errors during object construction.

- **`source/Classes/Database/DatabaseProperties/00_dp_base.ps1`**

  - Improved validation and error handling in `DatabasePropertiesBase::ConvertFromObject`.
  - Expanded switch statement for more readable property type conversion.
  - Ensures `null` inputs are properly caught with helpful errors.

- **`source/Classes/Database/DatabaseProperties/01_dp.ps1`**

  - Improved logic in `notion_databaseproperties::ConvertFromObject` to handle hashtables, custom objects, and existing instances more flexibly.
  - Added internal validation to `Add()` method to enforce proper typing and error reporting.

- **`source/Classes/Database/DatabaseProperties/09_dp_formula.ps1`**

  - Improved structure conversion logic with validation for missing `expression` field.
  - Added constructor-level documentation and default handling in `notion_formula_database_property`.

- **`source/Classes/Database/DatabaseProperties/12_dp_multi_select.ps1`**

  - Refactored `add` method to include validation for color and item limits.
  - Enhanced constructor overloads to allow immediate option injection.

- **`source/Classes/Database/DatabaseProperties/13_dp_number.ps1`**

  - Refined error checking for `notion_number_database_property_structure`.
  - Streamlined constructor input parsing and enum conversion.

- **`source/Classes/Database/DatabaseProperties/16_dp_relation.ps1`**

  - Removed `database_id` from structure constructors where no longer applicable.
  - Improved validation and error handling in all classes related to `notion_relation_database_property`.
  - Fixed improper use of `-invalidData` parameter in `Write-Error`.

- **`source/Classes/Database/DatabaseProperties/19_dp_select.ps1`**

  - Added overloads to `notion_select_database_property_structure` for adding options with or without colors and IDs.
  - Improved error handling and capped item count to 100.
  - Clarified and improved structure population logic.

- **`source/Classes/Database/DatabaseProperties/20_dp_status.ps1`**

  - Introduced constructors and `add` methods for programmatically building `notion_status_database_property_structure`.
  - Added null-checks and error validation in `ConvertFromObject` to reduce conversion-time failures.

- **`source/Classes/Database/DatabaseProperties/21_dp_title.ps1`**

  - Removed obsolete `TODO` comment.
  - Minor formatting cleanup.

- **`source/Classes/Database/DatabaseProperties/23_dp_unique_id.ps1`**

  - Improved null checking and early return in `ConvertFromObject`.
  - Replaced all raw type checks with consistent, safe PowerShell exception handling.
  - Reformatted parameter block and function declaration to align with PowerShell style standards.

### Fixed

- **`source/Classes/Database/01_database.ps1`**
  - Fixed constructor to ensure all kind of possible parameter types are handled correctly, including rich text objects for `title`.
- **`source/Classes/Database/DatabaseProperties/16_dp_relation.ps1`**
  - Fixed Write Error parameters to use `-Category InvalidData`, fixed the error message to include the actual type value, and removed the `-invalidData` parameter which is not a valid parameter for `Write-Error`.

## [0.11.0] - 2025-07-01

### Added

- **`source/Public/Block/Pdf/New-NotionPdfBlock.ps1`**

  - Implemented `New-NotionPdfBlock` to generate a Notion PDF block from provided caption and URL.

- **`source/Public/Block/Video/New-NotionVideoBlock.ps1`**

  - Implemented `New-NotionVideoBlock` to create a Notion video block with specified input.

- **`tests/Unit/Public/Block/New-NotionPdfBlock.Tests.ps1`**

  - Added unit tests for `New-NotionPdfBlock`, validating block construction from caption and URL.

- **`tests/Unit/Public/Block/New-NotionVideoBlock.Tests.ps1`**
  - Added unit tests for `New-NotionVideoBlock`, covering basic functionality and input validation.

### Fixed

- **`/workspaces/Notion/source/Classes/Block/27.99_Table.ps1`**
  - Fixed `[Table_structure]::ConvertFromObject()`

### Removed

- Removed unimplemented placeholder versions of these functions from the `Cmds` folder after relocating and implementing them.
  - **`source/Public/Block/Cmds/Pdf/New-NotionPdfBlock.ps1`**
  - **`source/Public/Block/Cmds/Video/New-NotionVideoBlock.ps1`**

## [0.10.0] - 2025-06-27

### Added

- **`.devcontainer/setup.ps1`**

  - Added logic to ensure the `.dotnet/tools` directory is prepended to `$env:PATH` if not already present, improving the reliability of dotnet tool availability in devcontainers.

- **`GitVersion.yml`**

  - Updated the `hotfix` branch regex to also match `bugfix` prefixes, enhancing support for multiple fix naming conventions.

- **`source/Private/Invoke-TransposeTable.ps1`**

  - Introduced `Invoke-TransposeTable`, a utility function that transposes a 2D array. Useful for converting row-major to column-major formats.

- **`source/Public/Block/Image/New-NotionImageBlock.ps1`**

  - Implemented `New-NotionImageBlock` to construct a `notion_image_block` from a file input.

- **`tests/Integration/Block/table.tests.ps1`**

  - Added integration tests verifying creation of table blocks with structured content.

- **`tests/QA/ModulePrefix.Tests.ps1`**

  - Introduced QA test to enforce module function naming conventions using `Verb-PrefixFunctionName` pattern.

- **`tests/Unit/Classes/Block/27.99_Table.tests.ps1`**

  - Added comprehensive unit tests for `Table_structure` and `notion_table_block` classes, covering constructors, methods, and conversion behavior.

- **`tests/Unit/Private/Invoke-TransposeTable.Tests.ps1`**

  - Introduced unit tests for `Invoke-TransposeTable`, validating matrix transposition and error handling for invalid input.

- **`tests/Unit/Public/Block/New-NotionTableBlock.Tests.ps1`**
  - Added extensive unit tests for `New-NotionTableBlock`, validating behavior across input types, flags, and edge cases.

### Changed

- **`source/Classes/Block/21_Image.ps1`**

  - Enhanced `notion_image_block.ConvertFromObject` to handle both `notion_file` objects and plain objects, improving robustness.

- **`source/Classes/Block/27.2_TableRow.ps1`**

  - Updated `TableRow_structure.ConvertFromObject` to short-circuit if input is already a `TableRow_structure` instance, avoiding unnecessary processing.

- **`source/Classes/Block/27.99_Table.ps1`**

  - Modified `addRow` and `addRows` to set `has_children` flag when adding rows, ensuring block state consistency.

- **`source/Public/Block/_RichText/New-NotionRichText.ps1`**

  - Updated the `Annotations` parameter to inherit defaults from parent object when unspecified.

- **`tests/Integration/Block/callout.tests.ps1`**

  - Adjusted emoji and color properties of callout blocks to align with expected test results.

- **`tests/Unit/Classes/Page/PageProperties/pp_checkbox.Tests.ps1`**

  - Fixed path resolution logic to correct import of project resources.

- **`tests/Unit/Classes/Parent/parent.Tests.ps1`**
  - Improved error handling for invalid parent types in `notion_parent.ConvertFromObject`.

### Fixed

- **`source/Public/Block/Table/New-NotionTableBlock.ps1`**

  - Renamed function from `New-NotionTable` to `New-NotionTableBlock` and significantly refactored its logic to support structured inputs (e.g., hashtables).
  - Corrected behavior for handling column and row headers.
  - Added support for optional pivoting of data and validation of inputs.

- **`source/Public/Block/TableRow/New-NotionTableRowBlock.ps1`**
  - Renamed function from `New-NotionTableRow` to `New-NotionTableRowBlock` and updated references to match, ensuring correct module export and functionality.

## [0.9.2] - 2025-06-24

- **.github/workflows/generate-project-page.yml**
  - Only run when the changelog was updated

## [0.9.1] - 2025-06-24

### Fixed

- **.github/workflows/update-changelog-on-release.yml**
  - Included Dependency installation

## [0.9.0] - 2025-06-24

### Added

- **.github/workflows/update-changelog-on-release.yml**
  - Added a GitHub Actions workflow to automatically update the changelog upon release.
- **github/workflows/publish.yml**
  - Added a exclusion for ChangeLog.md changes and commits by the bot user to prevent unnecessary workflow runs.

## [0.8.0] - 2025-06-23

### Added

- **source/Classes/Block/RichText/01_Rich_Text.ps1**
  - Added Factory method `::Create` to instantiate `notion_rich_text` objects from various input types.
  - Added prototype of `ConvertFromMarkdown` method to convert Markdown text to `notion_rich_text` objects.
- **source/Classes/Parent/00_parent.ps1**
  - Added Recommended Action for unknown parent types in the `ConvertFromObject` method.
- **source/Public/Block/Code/New-NotionCodeBlock.ps1**
  - Added Aliases for `text`: `code`, `content`, for better flexibility in block creation.
- **source/Public/Block/\_RichText/New-NotionRichText.ps1**
  - Included Possibility to pass a Markdown via `-MarkdownText`
- **source/Public/Emoji/New-NotionEmoji.ps1**
  - Added new function to create `notion_emoji` objects from strings.
- **tests/Integration/Block/callout.tests.ps1**
  - Added integration tests for `New-NotionCalloutBlock` cmdlet, covering various scenarios and rich text handling.
- New Unit Tests for several classes:
  - `tests/Unit/Classes/Emoji/Custom_Emoji.Tests.ps1`
  - `tests/Unit/Classes/Emoji/Emoji.Tests.ps1`
  - `tests/Unit/Classes/Page/PageProperties/pp_checkbox.Tests.ps1`
  - `tests/Unit/Classes/Parent/parent.Tests.ps1`
  - `tests/Unit/Classes/User/user.Tests.ps1`
- New Unit Tests for several functions:
  - `tests/Unit/Public/Block/Callout/New-NotionCalloutBlock.Tests.ps1`
  - `tests/Unit/Public/Emoji/New-NotionEmoji.Tests.ps1`

### Changed

- renamed `icon_type` to `notion_icon_type`

### Fixed

- **source/Classes/Block/05_Bookmark.ps1**
  - Corrected constructors to (remove call to base class constructor)
- **source/Classes/Block/RichText/Type/01_Rich_text_text.ps1**
  - Fixed `ConvertFromObject` in main class and structure class to handle both string and object inputs correctly, ensuring robust rich text handling.
  - Also fix href handling in the constructor to ensure it is set correctly when provided.
- **source/Classes/Emoji/02_Custom_Emoji.ps1**
  - hardcoded the `type` property to `custom_emoji` in the constructor, as it is required by the Notion API.
- **source/Public/Block/Callout/New-NotionCalloutBlock.ps1**
  - Switched to object array for `rich_text` parameter to allow multiple rich text objects, improving flexibility in block creation.
- **source/Public/Block/\_RichText/New-NotionRichText.ps1**
  - Fixed conversion of rich_text, by passing it as an object to `[rich_text]::ConvertFromObjects`, ensuring consistent handling of rich text objects.
- **source/Public/Parent/New-NotionParent.ps1**
  - Switched to factory method `::Create` to ensure the conversion logic is handled by the class itself, improving consistency and maintainability. Also initalize the id to an empty string if not provided, to ensure the object is always in a valid state and can be created without errors.

### Removed

- **source/Classes/Block/RichText/Type/03_Rich_text_equation.ps1**
  - Duplicate constructor with one parameter removed, PowerShell does not support this syntax.

### Deprecated

- **source/Public/Block/LinkPreview/New-NotionLinkPreviewBlock.ps1**
  - Deprecated `New-NotionLinkPreviewBlock` cmdlet, as the Notion API does not support creating link preview blocks directly.
  - Added a error message to inform users about the deprecation.

## [0.7.0] - 2025-06-19

### Added

- **.gitignore**
  - Added rules to exclude diff files (`*.diff`, `diff.*`) from version control.
- **source/Classes/Parent/00_parent.ps1**
  - Created Factory method `::new` to instantiate `notion_parent` objects from various input types.
- **source/Public/Parent/New-NotionParent.ps1**
  - New function to create `parent` objects (`page_id`, `database_id`, `block_id`, `wordspace`)
- **source/Private/Remove-NullValuesFromObject.ps1**
  - Added docs
- **source/Private/Test-NotionApiSettings.ps1**
  - New function to validate Notion API settings, ensuring `NotionApiKey`, `NotionApiUri` and `NotionApiVersion` are set.
- **source/Public/File/New-NotionFile.ps1**
  - New function to create `notion_file` objects, supporting various file types and rich text captions.
- **source/Public/Page/Get-NotionPage.ps1**
  - Added `-Raw` parameter to return raw JSON data from the Notion API, allowing for more flexible data handling.
  - Added check of API Parameters to ensure `NotionApiKey`, `NotionApiUri`, and `NotionApiVersion` are set before making API calls.
- **tests/Unit/Classes/00_General/00_icon.tests.ps1**
  - Added unit tests for `notion_icon` class, covering various input types and conversion methods.

### Changed

- **.vscode/profile.ps1**

  - Simplified directory change logic to always set location to the Notion module path.

- **.vscode/settings.json**

  - Removed custom terminal profile definition for Linux (`Notion pwsh`), likely to simplify or standardize terminal configurations.

- **build.ps1**

  - Simplified `gitversion` alias creation by unconditionally defining the alias to `dotnet-gitversion`, removing conditional logic.

- **source/Classes/03_File/01_notion_file.ps1**

  - Refactored `ConvertFromObject` logic to simplify type checking and error handling.
  - Removed unimplemented `file_upload` type handling.

- **source/Classes/03_File/03_external_file.ps1**

  - Removed redundant constructor that accepted only a URL, consolidating object creation pathways.

- **source/Public/Block/\_RichText/New-NotionRichText.ps1**

  - Use handling in [richt_text] instead of maintaining separate logic in the cmdlet.

- **source/Public/Page/Get-NotionPageChildren.ps1**
  - Added connectivity check

### Fixed

- **source/Classes/00_General/00_icon.ps1**
  - Fixed `ConvertFromObject` to handle both string and object inputs correctly, ensuring robust icon handling.
  - Created factory method (::new) to instantiate `notion_icon` objects from various input types.
- **source/Classes/03_File/01_file.ps1**
  - Handle caption correctly in `ConvertFromObject`, ensuring its only processed if present.
- **source/Classes/03_File/02_hosted_file.ps1**
  - Added Constructor with two parameters: `url` and `expiry_time`, to support creation without caption and name.
  - Ensure the rich_text is converted correctly using `[rich_text]::ConvertFromObjects` for consistent rich text handling.
- **source/Classes/03_File/03_external_file.ps1**
  - Fixed `ConvertFromObject` to handle both string and object inputs correctly, ensuring robust external file handling.
  - Ensure rich_text is converted correctly using `[rich_text]::ConvertFromObjects` for consistent rich text handling.
- **source/Classes/Block/RichText/01_Rich_Text.ps1**
  - Fixed `ConvertFromObjects` to handle empty strings correctly (no conversion), and allow Object and
- **source/Public/Page/New-NotionPage.ps1**
  - Fixed `Icon` and `Cover` property handling
- **source/Private/Remove-NullValuesFromObject.ps1**

  - Fixed handling of empty strings and arrays only containing empty strings, ensuring they are removed from the object.

- **source/Public/Block/Paragraph/New-NotionParagraphBlock.ps1**
  - Fixed parameter handling, added example documentation

## [0.6.0] - 2025-06-16

### Added

- **Development Environment**

  - `.devcontainer/devcontainer.json`: Added VS Code extensions `github.vscode-github-actions` and `shd101wyy.markdown-preview-enhanced` for enhanced GitHub workflow and markdown preview.
  - `.vscode/extensions.json`: Added the same extensions to the recommended list.

- **Documentation and Site Generation**
  - `.github/templates/README.template.md`: Introduced a new README template that dynamically includes `README.md`, `CONTRIBUTING.md`, the Wiki homepage, and `CHANGELOG.md`.
  - `.github/workflows/generate-project-page.yml`: Created GitHub Actions workflow to deploy a Jekyll-based project page from a feature branch using `peaceiris/actions-gh-pages`.
  - `GemFile`: Added dependencies: `jekyll`, `minima`, `csv`, `logger`, `base64`.
  - `jekyll_config.yml`: Defined Jekyll site configuration including theme and SEO plugin.

### Changed

- **README and Assets**

  - `README.md`: Replaced deprecated `<center>` tag with `<p align="center">`, and updated image path.
  - `TSNotion_mini.png`: Moved to `assets/TSNotion_mini.png` for better organisation.

- **Development Environment Settings**

  - `.vscode/profile.ps1`: Removed conditional directory check to always set working location to the Notion module path.
  - `.vscode/settings.json`: Removed Linux terminal profile configuration and associated settings.

- **Build Script Behavior**

  - `build.ps1`: Simplified alias setup to always define `gitversion` for `dotnet-gitversion`.
  - `build.yaml`: Added `Create_ChangeLog_GitHub_PR` task to `publish` stage to write version number in `CHANGELOG.md` from latest GitHub release tag.

- **Class Definitions**

  - `source/Classes/03_File/01_notion_file.ps1`: Removed unsupported `"file_upload"` case from `Create` and `ConvertFromObject`.
  - `source/Classes/03_File/03_external_file.ps1`: Removed unused constructor for `notion_external_file` that only accepted a URL.

- **Block Type Handling**

  - `source/Classes/Block/04_Block.ps1`: Removed early return if input was already a `notion_block`.

- **Paragraph Block Structure**

  - `source/Classes/Block/23_Paragraph.ps1`: Removed constructors with `color` as second argument; simplified initialization.

- **PDF Block Structure**

  - `source/Classes/Block/24_PDF.ps1`: Refactored to use a new `PDF_structure` class, enabling rich text captions and stronger type safety.

- **Quote Block Structure**

  - `source/Classes/Block/25_Quote.ps1`: Simplified constructors and improved parsing in `ConvertFromObject` using rich text conversion.

- **Synced Block Structure**

  - `source/Classes/Block/26_Synced_Block.ps1`: Removed `Synced_Block_Duplicate_structure` class; streamlined synced block logic.

- **Table Row Logic**

  - `source/Classes/Block/27.2_TableRow.ps1`: Simplified cell-adding logic using direct `ForEach` with cleaner checks.

- **Table of Contents Block**

  - `source/Classes/Block/30_Table_Of_Contents.ps1`: Cleaned up constructor logic and enum parsing.

- **To-do Block Structure**

  - `source/Classes/Block/31_To_do.ps1`: Switched to `ForEach` for rich text and clarified argument handling.

- **Toggle Block Structure**
  - `source/Classes/Block/32_Toggle.ps1`: Rewrote constructors for better type clarity and streamlined text conversion.

## [0.5.0] - 2025-06-15

### Added

- **VSCode Configuration**

  - `.vscode/settings.json`: Configured `terminal.integrated.bracketedPasteMode`, disabled minimap, custom terminal profile, formatter preferences, and extension settings.
  - `.vscode/profile.ps1`: PowerShell profile to auto-import the module during VSCode sessions.
  - `.vscode/vsicons-custom-icons/`: Support for custom icons, including `file_type_pester.svg` and `copyFileToSystemPath.ps1`.

- **Build and Wiki Scripts**

  - `.build/Copy-WikiContent.ps1`: Script to copy wiki content from source to destination with flattened structure.
  - `.build/New-WikiSidebarFromPs1.ps1`: Generates `_Sidebar.md` from PowerShell and Markdown files.
  - `.build/README.md`: Documentation for adding custom build tasks and workflows.
  - `build.yaml`: Added `minibuild` task with steps for `Clean`, `Build_Module_ModuleBuilder`, and `Build_NestedModules_ModuleBuilder`.

- **Module Source Code**

  - `source/Classes/03_File/01_notion_file.ps1`: Static `Create` method to instantiate child objects based on file type.
  - `source/Classes/Block/RichText/01_Rich_Text.ps1`: `ConvertFromObjects` method to convert arrays or single objects into `rich_text[]`.
  - Various block classes (`Bookmark`, `Callout`, `ChildPage`, `Code`, `Image`, `Video`, etc.): New or refactored constructors, support for flexible input, `ConvertFromObject(s)` methods, support for `caption`, emoji, etc.
  - `source/Classes/Block/04_Block.ps1`: Improved error messages for unsupported and unknown block types with GitHub issue link.
  - `source/Classes/Emoji/01_emoji.ps1`: `ConvertFromObject` method to handle strings and emoji objects.
  - `source/Public/Block/New-NotionBlock.ps1`: Generic factory function to create Notion blocks.
  - `source/Public/Block/Cmds/*`: Many new cmdlets like `New-NotionBookmarkBlock`, `New-NotionCalloutBlock`, etc.
  - `docs/Enums/`: Markdown documentation for all enums used in the module.
  - `source/WikiSource/`: Wiki source files including setup guide, FAQ, and integration images.

- **Tests**
  - `tests/Integration/Block/testpage.tests.ps1`: Improved logic and error message validation.
  - `tests/Integration/PageProperties/testpage.tests.ps1`: Validation for page property types.
  - `tests/Unit/Classes/Block/`: Unit tests for many block classes.
  - Additional tests for new constructors, block types, and unsupported block error messages.

### Changed

- **General Refactoring**

  - Refactored many constructors across block classes to support more flexible input and consistent use of `ConvertFromObjects`.
  - `source/Classes/Emoji/01_emoji.ps1`: Improved emoji conversion logic.
  - `source/Enum/*`: Added missing enum values and documentation links.

- **Configuration Files**
  - `.vscode/analyzersettings.psd1`: Relaxed some analyzer rules (e.g., allowed `Write-Host`).
  - `.github/ISSUE_TEMPLATE/`: Updated templates to reflect support for cmdlets, classes, and enums.
  - `README.md`: Added badges, logo, and improved getting started section.
  - `RequiredModules.psd1`: Switched to Pester Version 6.
  - `build.ps1`: Added tasks `Generate_Wiki_Sidebar_From_Ps1` and `Copy_Wiki_Content_Custom`.

### Fixed

- **Class Fixes**

  - `source/Enum/01_notion_color.ps1`: Added `default_background` color.
  - `source/Classes/Block/32_Toggle.ps1`: Fixed class name and constructor.
  - `source/Classes/Block/33_Video.ps1`: Fixed constructors and file instantiation logic.
  - `source/Classes/Block/05_Bookmark.ps1`: Fixed constructors and `bookmark_structure` logic.
  - `source/Classes/Block/07_Bulleted_List_Item.ps1`: Fixed `rich_text` conversion in constructors.
  - `source/Classes/Block/08_Callout.ps1`: Fixed constructors and emoji handling.
  - `source/Classes/Emoji/01_emoji.ps1`: Fixed `ConvertFromObject` to handle strings and emoji objects.

- **Tests and Validation**
  - Improved error handling and validation in integration tests.
  - Enhanced input validation to prevent runtime errors.
  - Fixed `ConvertTo-Json` depth handling for complete serialization.
  - Fixed enum handling and added missing values.

## [0.3.0] - 2025-05-18

### Fixed

- Fix Wiki Sidebar
- Fix Logo in ReadMe

## [0.2.0] - 2025-05-18

### Added

- Documentation to Classes: Comment, Emoji, File, General, Page, Parent, User
- Documentation to Classes: Block, Database, DatabaseProperties
- Documentation to Classes: add relation between classes, in dedicated docs folder
- Documentation to all PSCmdlets
- prepared automatic Wiki Generation
- Add-NotionPageToDatabase, Move-NotionPageToArchive: prepared
- Get-NotionPageProperty: prepared and partly tested
- Update-NotionPageProperty: prepared
- Add-NotionDatabaseProperty, Remove-NotionDatabaseProperty, Move-NotionPageToArchive: prepared
- Add-NotionBlockToPage: prepared
- Get-NotionPageChildren: implemented
- Remove-NotionBlock: function to remove / trash a block
- Update-NotionBlock: function to update a block
- New-NotionTable: function to create a new table
- New-NotionTableRow: function to create a new table row

### Changed

- Module Manifest: Added Metadata
- Filenames: changed to match the cmdlet names
- ConvertTo-NotionObject: include property_item
- Disconnect-Notion: improve Confirm message
- Restore-NotionPage, Restore-NotionDatabase: add archived = $false, to ensure restore is possible from both trash and archive
- For changes in existing functionality.
- Remove-NotionPage: specify output type, fix code
- Get-NotionBlockChildren: refactored

### Removed

- page, Get-NotionPage: remove children
- TableCell: was only a wrongly implemented wrapper for rich_text

### Fixed

- Add-NotionHeaderToBlock: fix parameter types
- New-NotionHeader: switch to factory method of notion_heading_block
- block: fix ConvertFrom-Object
- Column List: fix ConvertFrom-Object
- Numbered List item: Fix constructors and color conversion to enum
- paragraph: added color in ConvertFrom-Object
- to_do: Fixed ConvertFrom-Object, added default constructor
- Heading: Adjusted implementation to match API Schema
- Remove-NullValuesFromObject: fix DateTime objects and remove empty arrays, include handling for nested arrays
- notion_table_block: implemented according to API Schema
- notion_table_row_block: implemented according to API Schema
- rich_text_text: handle primitive types correctly

### Security

- API Variables: switch from global to script scope
