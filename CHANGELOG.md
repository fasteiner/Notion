# Changelog for Notion

The format is based on and uses the types of changes according to [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- `Get-NotionBlockChildren` takes blocks, pages and IDs from the pipeline.
- Database properties have a `description`, and so do the options of select, multi-select and status properties.
- Status properties have `default_option`, and their options tell the `group`. `addOption()` adds an option with all fields.
- Number formats `bitcoin`, `nigerian_naira`, `pakistani_rupee` and `vietnamese_dong`.
- Properties of the types `location` and `last_visited_time` can be read.
- Numbered list items tell the start and the format of their list (read only).
- Block types `audio`, `heading_4`, `tab` and `link_to_page` with the commands `New-NotionAudioBlock`,
  `New-NotionTab`, `New-NotionTabBlock` and `New-NotionLinkToPageBlock`; `New-NotionHeadingBlock` accepts level 4.
  Custom blocks and meeting notes (`meeting_notes`, `transcription`) can be read.
- Database properties `button`, `place` and `verification`, page properties `button` and `place`.

- `Send-NotionFile` uploads a local file, large ones in parts, and returns a file object for a block, a file property, an
  icon or a cover. `Get-NotionFileUpload` shows the uploads (#86, #60)
- **`Get-NotionCustomEmoji`** lists the custom emojis of the workspace, or finds one by its exact name.
  The result can be used as an icon.
- **`New-NotionIcon`** creates an icon from Notion's own icon set, with name and color.
- Custom emojis and Notion's own icons are kept when a page or database is read. An icon of a
  type the module does not know yet is returned as `notion_unsupported_icon` with the original data.
- Documentation of the architecture and conventions, and a guide for moving to version 1.0
- **Query a database:** `Get-NotionDatabaseEntry` returns the entries of a database, with `-Filter`, `-Sort`, `-Property` and `-First` (#82).
- **Filters and sorts:** `New-NotionFilter` and `New-NotionSort` create the new classes `notion_property_filter`, `notion_compound_filter` and `notion_sort`; a hashtable in the format of the API works too (#82).
  A time without an offset is the local time, and a text that is no date is refused.
- **Search:** `Search-Notion` finds pages and databases by title (#43); an empty text is refused, because it would return everything.
- `Invoke-NotionApiCall -QueryParameter`: parameters for the address, also for POST requests. An array repeats its parameter.
- `Invoke-NotionApiCall -Form`: sends a `multipart/form-data` request, for example with a file.
- `Invoke-NotionApiCall -Raw`: returns the whole answer instead of the items of a list.
- `Invoke-NotionApiCall` warns when Notion ends a list early (`request_status`).
- `notion_unsupported_block`: stands for every block from Notion that has no class of its own or whose content cannot be read. It keeps `original_type`, the ID, the metadata and the original object in `raw`.
- `addChild()` and `addChildren()` work on every block class. The text blocks store the children in the field of the type (e.g. `paragraph.children`), where the API expects them; the other blocks store them in `children`.
- `New-NotionDatabaseProperty` and one command for each type of database property, for example
  `New-NotionSelectDatabaseProperty`. They make the definitions for `New-NotionDatabase`,
  `Update-NotionDatabase` and `Add-NotionDatabaseProperty`.
- `ToRequest()` of a page property and of `notion_pageproperties` returns what the API takes: only what can be written,
  `$null` where a value is cleared. `GetSkipped()` names the properties that are left out because sending them would
  lose something: unknown types, relations with more than 25 pages, verifications by somebody.
- Page and database properties are taken in the form of the Notion examples, without a type: `@{ Price = @{ number = 5 } }`.
  lose something: unknown types, relations with more than 25 pages, lists of 25 or more people or mentions,
  verifications by somebody.
- Page properties are taken in the form of the Notion examples, without a type: `@{ Price = @{ number = 5 } }`.
- Page properties of an unknown type, or with a value that cannot be read, are kept as `notion_unsupported_page_property`
  with `original_type` and `raw`.
- The same for databases: `ToRequest()` and `GetSkipped()` of `notion_databaseproperties`, and
  `notion_unsupported_database_property`. An unknown column is never sent as null, which would delete it.
- Documentation of the architecture and conventions, and a guide for moving to version 1.0
- Documentation of the architecture and conventions, and a guide for moving to version 1.0
- `Invoke-NotionApiCall -QueryParameter`: parameters for the address, also for POST requests. An array repeats its parameter.
- `Invoke-NotionApiCall -Form`: sends a `multipart/form-data` request, for example with a file.
- `Invoke-NotionApiCall -Raw`: returns the whole answer instead of the items of a list.
- `Invoke-NotionApiCall` warns when Notion ends a list early (`request_status`).
- `Move-NotionPage` moves a page below another page (#83)
- Page content as Markdown: `Get-NotionPageMarkdown` reads it (also into a file), `Add-NotionPageMarkdown` inserts,
  `Update-NotionPageMarkdown` replaces a text and `Set-NotionPageMarkdown` replaces the whole content (#84)
- Documentation of the architecture and conventions, and a guide for moving to version 1.0
- `notion_unsupported_block`: stands for every block without a class of its own. It keeps `original_type`, the ID, the metadata and the original object in `raw`.
- `addChild()` and `addChildren()` work on every block class and store the children where the API expects them.
- `New-NotionRichTextMention` mentions a person, a page, a database or a date in a text.
- `notion_unsupported_block`: stands for every block from Notion that has no class of its own or whose content cannot be read. It keeps `original_type`, the ID, the metadata and the original object in `raw`.
- `addChild()` and `addChildren()` work on every block class. The text blocks store the children in the field of the type (e.g. `paragraph.children`), where the API expects them; the other blocks store them in `children`.
- `notion_block.ToRequest()` returns a block in the form the API accepts, with its children in the field of the type.
- `Add-NotionBlock` inserts blocks at the start (`-Position Start`) or after a block (`-After`), into a page or a block (`-BlockId`), and without notifications (`-Silent`).
- The commands that create blocks accept input from the pipeline, and `-Children` where a block can have children.
- `New-NotionTableBlock` creates a table from any objects, for example `Get-Process | Select-Object Name, Id | New-NotionTableBlock`.
- `New-NotionSyncedBlock` creates an original with `-Children` or a copy with `-SyncedFrom`.
- `New-NotionColumnBlock` has the parameter `-WidthRatio`, `New-NotionNumberedListItemBlock` the parameter `-Color`. The icon of a callout can be the URL of an image.
- Database properties have a `description`, and so do the options of select, multi-select and status properties.
- Status properties have `default_option`, and their options tell the `group`. `addOption()` adds an option with all fields.
- Number formats `bitcoin`, `nigerian_naira`, `pakistani_rupee` and `vietnamese_dong`.
- Properties of the types `location` and `last_visited_time` can be read.
- Numbered list items tell the start and the format of their list (read only).
- Block types `audio`, `heading_4`, `tab` and `link_to_page` with the commands `New-NotionAudioBlock`,
  `New-NotionTab`, `New-NotionTabBlock` and `New-NotionLinkToPageBlock`; `New-NotionHeadingBlock` accepts level 4.
  Custom blocks and meeting notes (`meeting_notes`, `transcription`) can be read.
- Database properties `button`, `place` and `verification`, page properties `button` and `place`.

### Changed

- **Breaking:** `New-NotionParent` needs `-Type`, and `-Id` for every type except `workspace`.
- **Breaking:** the options in the definition of a database are `notion_select_option`, `notion_multi_select_option` and
  `notion_status_option`, derived from the old classes. An option without an id and a name throws.
- Select, multi-select and status properties take up to 1000 options, as Notion does (before: 100).
### Changed

- **Breaking:** a file of an unknown type throws an error instead of returning nothing with an error message
- **Breaking:** the `type` of an emoji is a string now, the enum `notion_icon_type` is gone.
- **Breaking:** `[notion_icon]::Create()` throws when neither a URL nor an expiry time is given.
  Before, it wrote an error and returned `$null`.
- **Breaking:** `New-NotionDatabase` creates the database in Notion; before, it only returned an object.
  `Add-NotionDatabaseToParent` is an alias of it. New: `-Description`, `-Icon`, `-Cover`, `-IsInline`.
- **Breaking:** `Edit-NotionDatabase` is now `Update-NotionDatabase`, `Move-NotionDatabaseToArchive` is now
  `Remove-NotionDatabase`; the old names are aliases. New in `Update-NotionDatabase`: `-Icon`, `-Cover`
  (`$null` removes them), `-IsInline` and `-InTrash`.
- The database commands take databases and IDs from the pipeline.
- **Breaking:** the `type` of a database property is a text, no longer a `notion_database_property_type`.
- **Breaking:** the classes of database properties throw on a wrong value, instead of writing an error.
- **Breaking:** `notion_rollup_database_property.rollup` is the definition of the rollup: relation, property and function.
- **Breaking:** `Update-NotionPageProperty` is now `Update-NotionPage`, `Move-NotionPageToArchive` is now
  `Remove-NotionPage`; the old names are aliases. `in_trash` and `archived` are aliases of `-InTrash`.
- **Breaking:** `Update-NotionPage` asks before it moves a page to the trash. `Restore-NotionPage` does not
  ask any more.
- The page commands take pages and IDs from the pipeline.
- **Breaking:** in `Update-NotionPage`, only `-PageId` can be given without its name, and `$null` for the
  icon or the cover removes it. An empty text clears the title.
- `Update-NotionPage` locks pages (`-IsLocked`), erases their content (`-EraseContent`) and removes icon and
  cover (`$null`). `notion_page` has `is_locked`.
- `New-NotionPage` takes a page, a database or a parent object as `-Parent`, also from the pipeline, and
  has `-WhatIf` and `-Confirm`. The old parameter names `parent_obj` and `parent_database` still work.
- **Breaking:** `Add-NotionPageToDatabase` is an alias of `New-NotionPage` now and needs a parent.
- **Breaking:** `New-NotionPage` writes the error `InvalidPage` instead of sending an incomplete page.
- **Breaking:** the `type` of a page property is a text, no longer a `notion_page_property_type`.
- **Breaking:** `[notion_pageproperties]` throws on a wrong value, instead of writing an error and adding it anyway.
- **Breaking:** `[notion_page]::ConvertFromObject()` throws for something that is no page. Before, it returned `$null`.
- **Breaking:** `Get-NotionPageProperty` returns a title, text, relation or people as one complete property, not one object
  for each part, and the result of a rollup, not the related pages.
- **Breaking:** `Edit-NotionDatabase` asks before it removes a property. Use `-Confirm:$false` in scripts.
- `Move-NotionPage` moves a page below another page (#83)
- Page content as Markdown: `Get-NotionPageMarkdown` reads it (also into a file), `Add-NotionPageMarkdown` inserts,
  `Update-NotionPageMarkdown` replaces a text and `Set-NotionPageMarkdown` replaces the whole content (#84)
- Documentation of the architecture and conventions, and a guide for moving to version 1.0
- **Publishing:** the module goes to the PowerShell Gallery only after build and tests are green on
  Linux, Windows and macOS, and exactly the package that was built is published. The job with the
  Gallery key installs nothing.
- **Build:** GitHub Actions and build modules are pinned to fixed versions.
- **Tests:** no Notion token is needed any more. `tests/Helpers/NotionTest.psm1` answers for the API
  with a local web server. The integration tests make their own page below `NOTION_TEST_PARENT`
  and trash it at the end; they run only with that id and `NOTION_BEARER_TOKEN`. What the quality
  tests still find missing is listed in `tests/QA/known-gaps.psd1`; the list only gets shorter.
- **Breaking:** an empty number, date, select, status, text or formula result of a page is `$null`
  (before: `0`, `""`, an empty object or an error).
- **Breaking:** a day without a time stays a day (`2026-09-15`; before: a time in UTC, east of UTC on the day before).
- **Breaking:** the date of a formula, a rollup and a verification is an object with `start`, `end` and `time_zone`.
- **Breaking:** users are read as `notion_people_user` or `notion_bot_user`. The mail address is in `person.email`
  (`person_email` is gone), what the API tells about a bot in `bot`.
- **Breaking:** the entries of a rollup array are page properties, not raw objects.
- **Tests:** every example in the help, the README, the wiki and `docs` is run without Notion
  (`tests/QA/examples.tests.ps1`). Examples that do not run yet are listed in
  `tests/QA/known-gaps.psd1`.
- Code blocks store the language in lower case, as the API requires it.
### Fixed

- An uploaded file keeps umlauts in its name. Image, PDF, video and audio blocks and callout icons with a file that has a
  name can be sent; the API refuses the name there (#86)

- `Add-NotionDatabaseProperty` keeps the description of a property, and the groups of a status property that was read from
  another database. Before, all its options ended up in "To-do" without a message.
- `New-NotionStatusDatabaseProperty` takes options that were read from a group with a name of its own.
- `New-NotionSelectDatabaseProperty`, `New-NotionMultiSelectDatabaseProperty` and `New-NotionStatusDatabaseProperty` keep the
  description and the group of an option, they were lost without a message.

- A list inside the list of blocks (`-Block $heading, $items`) is an error. Before, its blocks were missing on the page without a message.
- `[notion_block]::ConvertFromObject()` keeps the children of headings, synced blocks and tables.
- Files hosted by Notion, for example an uploaded image that was read from a page, are left out with a warning when blocks are added. Before, up to 100 blocks were rejected because of them. A block is sent without such an icon, and a column that would be empty gets an empty paragraph. Tab blocks without tabs are left out, too.
- Tab blocks inside a column are added with their tabs.
- **Breaking:** `[notion_block]::new()` no longer accepts a list of children. Use `addChildren()` of the block.
- The copy of a synced block is sent without the content of the original, and without a warning.

- Rich text in the form of the Notion examples, without a `type` (`@{ text = @{ content = 'Tuscan kale' } }`), works everywhere, also in `-Properties`. Long titles and descriptions are split like other texts.
- A title, a description or a text property with a mention is sent in the form Notion accepts. A property that was read and has a mention Notion only returns, such as the preview of a link, is left out with a warning instead of stopping the whole request.
- `Add-NotionDatabaseProperty` called a method that does not exist. It works now, takes several properties
  and databases from the pipeline and has `-WhatIf`.
- `Move-NotionDatabaseToArchive` did nothing: Notion ignored the field it sent.
- `Move-NotionDatabaseToArchive` did nothing: Notion ignored the field it sent. It moves the database to the
  trash now.
- The database commands return nothing after a failed request; before, it was an empty database.
- `created_time` and `last_edited_time` of a database are in the format of Notion, not in that of the computer.
- `-Title` takes numbers and other plain values as text.
- `Update-NotionPage`: the title is sent as a property, `-InTrash $false` brings a page back.
- A partial page no longer gets the current time as `created_time` and `last_edited_time`.
- `New-NotionPage` works below a page again; before, it created an empty page there. If a value cannot be
  used, it creates nothing. More than 100 blocks are added in several requests.
- Pages with an empty select or status, a title of several pieces, a date formula or a verification can be read.
- People properties keep people, bots and groups. Rollup numbers are not rounded. Dates have a `time_zone`.
- Columns of a page named `Count` or `Keys` are no longer lost.
- `[notion_page]::new("title")`, `add()` of a title and a rich text property, and a relation from page ids work.
- A new multi-select option gets no invented id.
- A page that comes without properties (only `object` and `id`) can be read.
- The changelog workflow passes its token under the name the build task reads.
- The changelog workflow leaves prereleases alone.

### Added

- `notion_unsupported_block`: stands for every block without a class of its own. It keeps `original_type`, the ID, the metadata and the original object in `raw`.
- `addChild()` and `addChildren()` work on every block class and store the children where the API expects them.

- `New-NotionRichTextMention` mentions a person, a page, a database or a date in a text.
- `notion_unsupported_block`: stands for every block from Notion that has no class of its own or whose content cannot be read. It keeps `original_type`, the ID, the metadata and the original object in `raw`.
- `addChild()` and `addChildren()` work on every block class. The text blocks store the children in the field of the type (e.g. `paragraph.children`), where the API expects them; the other blocks store them in `children`.
- `notion_block.ToRequest()` returns a block in the form the API accepts, with its children in the field of the type.
- `Add-NotionBlock` inserts blocks at the start (`-Position Start`) or after a block (`-After`), into a page or a block (`-BlockId`), and without notifications (`-Silent`).
- The commands that create blocks accept input from the pipeline, and `-Children` where a block can have children.
- `New-NotionTableBlock` creates a table from any objects, for example `Get-Process | Select-Object Name, Id | New-NotionTableBlock`.
- `New-NotionSyncedBlock` creates an original with `-Children` or a copy with `-SyncedFrom`.
- `New-NotionColumnBlock` has the parameter `-WidthRatio`, `New-NotionNumberedListItemBlock` the parameter `-Color`. The icon of a callout can be the URL of an image.

### Changed

- **Breaking:** `ConvertTo-NotionObject` throws for a value that is no Notion object (text, a number,
  a hashtable without `object` and `id`) and for an error answer of Notion.
- Mentions of custom emojis (`rich_text_mention_custom_emoji`) and of links (`rich_text_mention_link_mention`). Every other mention type is kept as `rich_text_mention_unsupported` with `original_type` and `raw`.
- `[rich_text]::Create()` creates mentions, for example from `[rich_text_mention_page]::new($pageId)`.
- `ToRequest()` of all rich text classes returns what the API accepts in a request. Mentions the API only returns (`link_preview`, `link_mention`, unknown types) are sent as text with their link.
- **`Get-NotionCustomEmoji`** lists the custom emojis of the workspace, or finds one by its exact name.
  The result can be used as an icon.
- **`New-NotionIcon`** creates an icon from Notion's own icon set, with name and color.
- Custom emojis and Notion's own icons are kept when a page or database is read. An icon of a
  type the module does not know yet is returned as `notion_unsupported_icon` with the original data.
- Documentation of the architecture and conventions, and a guide for moving to version 1.0
- **Comments:** `Get-NotionComment` lists the comments of a page (`-PageId`, `-Page`) or a block
  (`-BlockId`, `-Block`), complete across all pages of the answer (`-First`, `-PageSize` limit it),
  and retrieves one comment (`-CommentId`). `Add-NotionComment` adds a comment to a page, a block
  or a parent object, or a reply to a discussion (`-DiscussionId`); it can show a custom author name
  (`-DisplayName`, `-DisplayNameType`) and attach up to three uploaded files (`-FileUploadId`).
  `New-NotionComment` builds a comment object locally for `Add-NotionComment -Comment`.
- **Comments:** `Update-NotionComment` changes the text of a comment, `Remove-NotionComment` deletes
  one (with `-WhatIf` and confirmation). Notion allows both only for comments of the same
  integration; for others the commands say so instead of a bare "not found".
  `Add-NotionComment` also supports `-WhatIf` and `-Confirm`; rich text that cannot be converted
  ends in an error without a request.
- **Tests:** unit tests for the `notion_comment` class and the comment commands, and an integration
  test that comments on its own test page.
- The seven text blocks (bulleted list item, callout, numbered list item, paragraph, quote, to-do, toggle) share the base class `notion_text_block_structure` and all support color, children and `addRichText()`.
- `[notion_block]::ConvertFromObject()` finds the class by the name of the block type. A new block type only needs a class that follows the naming rule.
- **Breaking:** A block from Notion with an unknown type or unreadable content is returned as `notion_unsupported_block` instead of an error.
- **Breaking:** `[notion_block]::ConvertFromObject()` throws for input that is not a block, and for input without an ID that has an unknown type.
- **Breaking:** `created_by`, `last_edited_by`, `created_time` and `last_edited_time` stay empty when Notion did not send them.
- **Breaking:** `addChild()` stores a `notion_block` instead of a hashtable.
- **Breaking:** New quotes, to-dos, toggles and list items have an empty content object instead of `$null`.
- **Breaking:** An array inside `-CellData` of `New-NotionTableRowBlock` is one cell with several rich text parts, not several cells.
- **Breaking:** `$null` and an empty string create an empty cell.
- **Breaking:** Cell content that is neither a value nor rich text throws instead of being dropped.
- `Add-NotionBlockToPage` is now `Add-NotionBlock`. The old name is an alias.
- Parameters of the block commands are written in PascalCase and the text is always `-RichText`. The old names are aliases.
- The properties `column_list` and `column` are objects with a list `children`, as in the API.
- `text.link` of a rich text is an object with the property `url`, as in the API, not a string.
- `Get-NotionBlock` returns the children of the block down to `-maxDepth` in the property `children`. The content of child pages inside the block is not read.
- `New-NotionRichText`: the first positional parameter is the text, not the annotations. In the block commands only the text or the address is positional.
- `Update-NotionBlock` and `Remove-NotionBlock` accept blocks from the pipeline.
- **Breaking:** `Edit-NotionDatabase` asks before it removes a property. Use `-Confirm:$false` in scripts.
- **Breaking:** the `type` of a page property is a text, no longer a `notion_page_property_type`.
- **Breaking:** `[notion_pageproperties]` throws on a wrong value, instead of writing an error and adding it anyway.
- **Breaking:** the `type` of a database property is a text, no longer a `notion_database_property_type`.
- **Breaking:** the classes of database properties throw on a wrong value, instead of writing an error.
- **Breaking:** the `color` of an option is `$null`, not `default`, when it was not given. Notion then keeps the color it has.
- **Breaking:** `notion_rollup_database_property.rollup` is the definition of the rollup: relation, property and function.
- **Breaking:** the `type` of a page property is a text, no longer a `notion_page_property_type`.
- **Breaking:** `[notion_pageproperties]` throws on a wrong value, instead of writing an error and adding it anyway.
- **Breaking:** `Edit-NotionDatabase` asks before it removes a property. Use `-Confirm:$false` in scripts.
- **Breaking:** The date of a mention is a `notion_date_page_property_structure`, the same class as in a date property: `start` and `end` are text, a day stays a day (`2022-12-16`), and there is a `time_zone`. `rich_text_mention_date_structure` is removed.
- **Breaking:** `[rich_text]::ConvertFromObject()` throws for objects without a type and for unknown types.
- **Breaking:** Template mentions are created from `today`, `now` or `me`. Every other value throws.
- `[notion_annotation]::new()` accepts names, for example `@("bold", "code")`, and throws for an unknown name.
- **Breaking:** the `type` of an emoji is a string now, the enum `notion_icon_type` is gone.
- **Breaking:** `[notion_icon]::Create()` throws when neither a URL nor an expiry time is given.
  Before, it wrote an error and returned `$null`.
- **Publishing:** the module goes to the PowerShell Gallery only after build and tests are green on
  Linux, Windows and macOS, and exactly the package that was built is published. The job with the
  Gallery key installs nothing.
- **Build:** GitHub Actions and all build modules, also those the build modules need, are pinned to
  fixed versions. The project page is built
  by `.build/New-ProjectPage.ps1` instead of two foreign actions.
- **Version:** the next release is 1.0.0.
- **Tests:** no Notion token is needed any more. `tests/Helpers/NotionTest.psm1` answers for the API
  with a local web server. The integration tests make their own page below `NOTION_TEST_PARENT`
  and trash it at the end; they run only with that id and `NOTION_BEARER_TOKEN`. What the quality
  tests still find missing is listed in `tests/QA/known-gaps.psd1`; the list only gets shorter.
- **Breaking:** `Invoke-NotionApiCall` returns complete lists. Before, a list ended after 100 items without a hint. Use `-First` for fewer.
- **Breaking:** `Invoke-NotionApiCall -PageSize` alone does not limit the result any more, and `-First 0` is an error.
- **Breaking:** an empty list returns nothing instead of the list object.
- **Breaking:** a request that fails writes one error with a category, an error id (for example `Notion.object_not_found`) and Notion's explanation. This includes a lost connection, which was silent before. `-ErrorAction Stop` with `try` and `catch` works.
- **Breaking:** `Invoke-NotionApiCall -Uri` is mandatory, and a full address has to belong to the connected API. Addresses have to be https, except for a server on the same computer.
- **Breaking:** `Invoke-NotionApiCall` returns dates as the text that Notion sent, with their time zone, instead of a local `DateTime`.
- **Breaking:** `Connect-Notion` and `Disconnect-Notion` write their message to the verbose stream instead of the console.
- `Connect-Notion` works for a workspace that has not shared a page with the integration yet, and says why a connection fails.
- The key is checked before it is sent, white space around it is removed.
- The log file has one line for each request, without its content. A log file that cannot be written is a warning.
- A request without an answer ends after 90 seconds, sending a file after 15 minutes.
- `Connect-Notion -ApiUrl` is the new name of `-notionURL`, which stays as an alias.
- Requests that Notion slows down (HTTP 429 and 529) are sent again up to five times, after the time Notion asks for. GET requests are also repeated after a server error.
- **Breaking:** an empty number, date, select, status, text or formula result of a page is `$null`
  (before: `0`, `""`, an empty object or an error).
- **Breaking:** a day without a time stays a day (`2026-09-15`; before: a time in UTC, east of UTC on the day before).
- **Breaking:** a time keeps its offset (`2026-09-15T09:00:00.000+02:00`; before: converted to UTC). Dates are taken as
  `[datetime]`, `[DateTimeOffset]` or ISO 8601 text; other text is refused.
- **Breaking:** the date of a formula, a rollup and a verification is an object with `start`, `end` and `time_zone`.
- **Breaking:** users are read as `notion_people_user` or `notion_bot_user`. The mail address is in `person.email`
  (`person_email` is gone), what the API tells about a bot in `bot`.
- **Breaking:** the entries of a rollup array are page properties, not raw objects.
- Code blocks store the language in lower case, as the API requires it.
- **Tests:** every example in the help, the README, the wiki and `docs` is run without Notion
  (`tests/QA/examples.tests.ps1`). Examples that do not run yet are listed in
  `tests/QA/known-gaps.psd1`.
- Code blocks store the language in lower case, as the API requires it.
- **Breaking:** An array inside `-CellData` of `New-NotionTableRowBlock` is one cell with several rich text parts, not several cells.
- **Breaking:** `$null` and an empty string create an empty cell.
- **Breaking:** Cell content that is neither a value nor rich text throws instead of being dropped.
- Code blocks store the language in lower case, as the API requires it.
- **Breaking:** the options in the definition of a database are `notion_select_option`, `notion_multi_select_option` and
  `notion_status_option`, derived from the old classes. An option without an id and a name throws.
- Select, multi-select and status properties take up to 1000 options, as Notion does (before: 100).

### Removed

- **Breaking:** the classes `notion_unfurl_attribute`, `notion_sub_type_unfurl_attribute`,
  `notion_sub_type_child_unfurl_attribute` and `notion_section_unfurl_attribute`. No command used them.
- **Breaking:** `[rich_text]::ConvertFromMarkdown()`, which created text the API rejects and lost characters.
- `ToJson()` of `rich_text_mention` and `rich_text_mention_database`, which always failed.
- `New-NotionBlock`: use the command of the block type, for example `New-NotionParagraphBlock`.
- `Add-NotionHeaderToBlock`, which never worked: use `New-NotionHeadingBlock` and `Add-NotionBlock`.
- `New-NotionChildPageBlock`, `New-NotionChildDatabaseBlock` and `New-NotionLinkPreviewBlock`: the API cannot create these blocks.
- `New-NotionRichText -MarkdownText`, which was never implemented.
- **Breaking:** `Invoke-NotionApiCall` returns complete lists. Before, a list ended after 100 items without a hint. Use `-First` for fewer.
- **Breaking:** an empty list returns nothing instead of the list object.
- **Breaking:** a request that fails writes one error with a category, an error id (for example `Notion.object_not_found`) and Notion's explanation. This includes a lost connection, which was silent before. `-ErrorAction Stop` with `try` and `catch` works.
- **Breaking:** `Invoke-NotionApiCall -Uri` is mandatory, and a full address has to belong to the connected API. Addresses have to be https, except for a server on the same computer.
- **Breaking:** `Invoke-NotionApiCall` returns dates as the text that Notion sent, with their time zone, instead of a local `DateTime`.
- **Breaking:** `Connect-Notion` and `Disconnect-Notion` write their message to the verbose stream instead of the console.
- `Connect-Notion` works for a workspace that has not shared a page with the integration yet, and says why a connection fails.
- `Connect-Notion -ApiUrl` is the new name of `-notionURL`, which stays as an alias.
- Requests that Notion slows down (HTTP 429 and 529) are sent again up to five times, after the time Notion asks for. GET requests are also repeated after a server error.
- **Tests:** every example in the help, the README, the wiki and `docs` is run without Notion
  (`tests/QA/examples.tests.ps1`). Examples that do not run yet are listed in
  `tests/QA/known-gaps.psd1`.
- Code blocks store the language in lower case, as the API requires it.
- The unused Active Directory parameters of the internal log function.
- **Breaking:** `New-NotionDatabasePropertyObject`, which was empty. Use `New-NotionDatabaseProperty`.
- The unused Active Directory parameters of the internal log function.
- `Update-NotionBlock`: a caption that was emptied is cleared in Notion instead of being kept without a message.
- `Update-NotionBlock` works for image, video, PDF and file blocks. The API rejected every update of them.
- Children, missing colors and callout icons of the type `file` or `external` are no longer lost or rejected when text blocks are read.
- Text blocks can be created from a text alone, for example `[notion_quote_block]::new("text")`.
- `Add-NotionBlock`, `New-NotionPage` and `Update-NotionBlock`: blocks were rejected by the API because read-only fields such as `archived` were sent with them. Blocks the API cannot create are left out with a warning. Another warning says which blocks have children that were not read.
- Table cells with several texts and empty table cells are sent correctly.
- `New-NotionTableBlock` keeps every value in its column when a hashtable has no value for one of them, and keeps
  columns that only a later row has.
- A row added to an empty table sets its width. A row with another number of cells is refused, Notion would refuse the table.
- `Invoke-TransposeTable` (used for tables with a row header) keeps cells with several parts, empty cells and tables with one column.
- Table rows are read with their content. A cell with several rich text parts stays one cell, and empty cells keep their place.
- `Remove-NullValuesFromObject` no longer empties nested arrays (table cells) and arrays of strings or numbers.
- `Add-NotionBlock` respects the limits of a request (100 blocks in a list, 1,000 in total, two levels of children, 500 KB) and sends more in several requests. If one fails, an error says what was added.
- `New-NotionTableBlock` reads a column named `Keys` correctly, and leaves a missing value in a column named `Count` or `Length` empty.
- Texts with more than 2,000 characters, also in table cells, are split, as the API requires.
- Callout and code blocks lost their text when color, icon or language were not given. The language defaults to `plain text`.
- Bulleted list items without a color, columns with children, and links in a text did not work.
- PDF, video and image blocks lost a file passed directly with `-File`.
- `New-NotionTableBlock -HasRowHeader` keeps empty cells and tables with one column in their place.
- `New-NotionParagraphBlock` lost the color `[notion_color]::blue`.
- Annotations without a color, for example `@{ bold = $true }`, failed.
- `New-NotionTableBlock`: a row without one of the values moved the others to the wrong column.
- Mentions keep their target, text and link. A mention of a date no longer makes the block unreadable.
- `[rich_text]::ConvertFromObject()` no longer returns `$null` for strings and for existing objects of type text, and turns numbers, booleans and dates into text. The text does not depend on the language of the computer: `1.5`, `2026-12-26`, `2026-12-26 17:05`.
- Pages with an empty select or status, a title of several pieces, a date formula or a verification can be read.
- People properties keep people, bots and groups. Rollup numbers are not rounded. Dates have a `time_zone`.
- Columns of a page named `Count` or `Keys` are no longer lost.
- `[notion_page]::new("title")`, `add()` of a title and a rich text property, and a relation from page ids work.
- A new multi-select option gets no invented id.
- A page that comes without properties (only `object` and `id`) can be read.
- The changelog workflow passes its token under the name the build task reads.
- Code blocks know the 18 missing languages (for example `toml`, `hcl`, `assembly`, `solidity`). A language the module does not know can be read and no longer makes the page unreadable.
- Numbers and dates given as text of a block, for example `1..3 | New-NotionParagraphBlock`, were lost.
- `New-NotionTableBlock` accepts every kind of list, for example the result of `.Where()`.
- `Invoke-TransposeTable` (used for tables with a row header) keeps cells with several parts, empty cells and tables with one column.
- Table rows are read with their content. A cell with several rich text parts stays one cell, and empty cells keep their place.
- `Remove-NullValuesFromObject` no longer empties nested arrays (table cells) and arrays of strings or numbers.

### Fixed

- `Get-NotionDatabaseEntry -Filter` refuses an empty value, such as `$null`. It was ignored, and all
  entries were returned.
- The example of `Update-NotionDatabase` that adds an option stops if the database or the property cannot
  be read, or the property is of another type. Before, it could remove all other options.
- `Add-NotionDatabaseProperty` called a method that does not exist. It works now, takes several properties
  and databases from the pipeline and has `-WhatIf`.
- `Move-NotionDatabaseToArchive` did nothing: Notion ignored the field it sent.
- `Move-NotionDatabaseToArchive` did nothing: Notion ignored the field it sent. It moves the database to the
  trash now.
- The database commands return nothing after a failed request; before, it was an empty database.
- `created_time` and `last_edited_time` of a database are in the format of Notion, not in that of the computer.
- `-Title` takes numbers and other plain values as text.
- `Update-NotionPage`: the title is sent as a property, `-InTrash $false` brings a page back.
- A partial page no longer gets the current time as `created_time` and `last_edited_time`.
- `New-NotionPage` works below a page again; before, it created an empty page there. If a value cannot be
  used, it creates nothing. More than 100 blocks are added in several requests.
- Pages with an empty select or status, a title of several pieces, a date formula or a verification can be read.
- People properties keep people, bots and groups. Rollup numbers are not rounded. Dates have a `time_zone`.
- Columns of a page named `Count` or `Keys` are no longer lost.
- `[notion_page]::new("title")`, `add()` of a title and a rich text property, and a relation from page ids work.
- A new multi-select option gets no invented id.
- A page that comes without properties (only `object` and `id`) can be read.
- The changelog workflow passes its token under the name the build task reads.
- The module can be imported while another copy of it is loaded (a second version, or another folder).
  Before, that failed with "Accelerator already exists". Removing the module no longer writes a `True`
  for each class.
- **`ConvertTo-NotionObject`:** nothing is lost any more. An answer of Notion that has no class or
  cannot be read is returned as `notion_unsupported_object` with the original data, and a "template"
  no longer ends the conversion. `$null` returns nothing, an object that is converted already comes
  back as the same instance, and the command writes nothing to the console.
- Comments can be read: `rich_text` of `notion_comment` is a list.
- `Remove-NotionDatabaseProperty` removes the property; before, it sent an empty request. `-WhatIf` and
  `-Confirm` work now, databases and property objects can be piped in.
- `Edit-NotionDatabase` removes properties given as `$null`, sends only what was given and has `-WhatIf`
  and `-Confirm`. A property that cannot be converted stops the command instead of getting lost.
- Database properties named like a member of a hashtable (`Count`, `Keys`) are no longer lost.
- Pages with an empty select or status, a title of several pieces, a date formula or a verification can be read.
- People properties keep people, bots and groups. Rollup numbers are not rounded. Dates have a `time_zone`.
- Columns of a page named `Count` or `Keys` are no longer lost.
- `[notion_page]::new("title")`, `add()` of a title and a rich text property, and a relation from page ids work.
- A new multi-select option gets no invented id.
- The definition of a rollup in a database is read, it was always empty. Fixes #53.
- `[notion_relation_database_property]::new()` works. A relation without a database is refused, not sent.
- `[notion_page]::new($parent, $properties)` takes properties as a hashtable.
- `Get-NotionPageProperty` returns an empty property as such, not nothing. Pages and page ids can be piped in, and names work.
- `Remove-NotionDatabaseProperty` removes the property; before, it sent an empty request. `-WhatIf` and
  `-Confirm` work now, databases and property objects can be piped in.
- `Edit-NotionDatabase` removes properties given as `$null`, sends only what was given and has `-WhatIf`
  and `-Confirm`. A property that cannot be converted stops the command instead of getting lost.
- Database properties named like a member of a hashtable (`Count`, `Keys`) are no longer lost.
- A page that comes without properties (only `object` and `id`) can be read.
- The changelog workflow passes its token under the name the build task reads.
- `New-NotionFile` accepts `-Url` together with `-Caption` and `-ExpiryTime`, takes type, name and address by position, and no longer needs an expiry time for a file hosted by Notion.
- `notion_comment` reads comments as the API returns them: parent (page or block), author,
  several rich text parts, `attachments` and `display_name`; a reply to a discussion needs no parent,
  and given creation and edit times are kept.
- A page that comes without properties (only `object` and `id`) can be read.
- The changelog workflow passes its token under the name the build task reads.
- Code blocks know the 18 missing languages (for example `toml`, `hcl`, `assembly`, `solidity`). A language the module does not know can be read and no longer makes the page unreadable.
- `-First` with more items than one answer holds no longer runs forever.
- A body that cannot become JSON is an error. Before, the request was sent without its body.
- An answer that is not from Notion, for example the sign-in page of a proxy, is an error.
- Databases and pages with property names that differ in upper and lower case only (`C1` and `c1`), or with an empty name, are read completely.
- `-APIVersion` applies to its own call only, also in lists with several answers.
- Umlauts and emojis are sent correctly in PowerShell versions before 7.4.
- The session's `$Error` list is no longer cleared.
- The body that is passed to `Invoke-NotionApiCall` is no longer changed.
- Children, missing colors and callout icons of the type `file` or `external` are no longer lost or rejected when text blocks are read.
- Text blocks can be created from a text alone, for example `[notion_quote_block]::new("text")`.
- A page that comes without properties (only `object` and `id`) can be read.
- The changelog workflow passes its token under the name the build task reads.
- `Add-NotionBlockToPage`, `New-NotionPage` and `Update-NotionBlock`: blocks were rejected by the API because read-only fields such as `archived` were sent with them. Blocks the API cannot create are left out with a warning. Another warning says which blocks have children that were not read.
- Table cells with several texts and empty table cells are sent correctly.
- Code blocks know the 18 missing languages (for example `toml`, `hcl`, `assembly`, `solidity`). A language the module does not know can be read and no longer makes the page unreadable.
- The copy of a synced block is sent without the content of the original, and without a warning.

### Changed

- **Documentation:** README, start page, questions and answers and the help topic `about_Notion` are
  rewritten: a first block in a minute, examples that run, and how to get a token in Notion today.

### Fixed

- **Wiki:** links between the pages work in the wiki and in the repository (#57).
- The examples no longer show the token on the screen while it is typed.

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
