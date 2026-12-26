# Data sources: design

> **Being built.** Plan for [#81](https://github.com/fasteiner/Notion/issues/81), after version 1.0. Stages 1 and 2 are done.

Since API version `2025-09-03`, a Notion database is a container for one or more **data sources**. The columns and the pages belong to a data source. This page says how the module supports them without breaking what works today.

## In short

1. The module stays on `2022-06-28`. Only the new commands send `2025-09-03`, with each of their requests.
2. **Stage 1 reads**, stage 2 writes. Stage 1 also makes databases with several data sources usable; today Notion refuses them.
3. Changing the default version is a stage of its own, and a new major version.

## What Notion does

Checked against the API:

| Request | `2022-06-28` | `2025-09-03` |
|---|---|---|
| `GET`, `PATCH /data_sources/{id}`, `POST /data_sources/{id}/query` | not available (`invalid_request_url` for `GET`) | works |
| `POST /pages` with the parent `data_source_id` | works | works |
| A relation column with `data_source_id` | accepted | works |
| `GET /databases/{id}` | columns in `properties` | no `properties`, no `created_by`, no `last_edited_by`; new are `data_sources`, `is_locked` and `show_data_source_title` |
| `POST /search`, filter `database` | works | refused, the value is `data_source` |

The id of a database and the id of its data source are different, also if there is only one.

Also checked, with a database made for it with two data sources:

- With `2022-06-28`, reading, changing or querying such a database, creating a page in it and a relation to it fail with `validation_error`. `additional_data` has `error_type: multiple_data_sources_for_database` and the ids in `child_data_source_ids`. The relation was not checked.
- `POST /pages` with the parent `data_source_id` and `POST /pages/{id}/move` to a `data_source_id` work with `2022-06-28`, also there. The answer names the database as the parent; with `2025-09-03` it names both.

## Decisions

**The version belongs to the command.** `Invoke-NotionApiCall` already has `-APIVersion`. The commands for data sources pass one constant of the module, `$script:NotionDataSourceVersion`. `Connect-Notion` does not offer `2025-09-03`: with it, `Get-NotionDatabase` would return a database without columns, and the search would fail.

**One class for the columns.** `notion_data_source` uses `notion_databaseproperties`, with its rules for `$null`, removing a column and unknown types. There is no second set of property classes.

**A data source is a parent.** `notion_data_source_parent` has `data_source_id`, and `database_id` where Notion returns it. A request has only `data_source_id`.

**Databases with one data source work as before.** Nobody has to know the new ids. Commands that take a database keep doing so.

**No guessing.** If a database has several data sources and a command needs one, it stops with an error that lists the names and ids. It never takes the first one.

## Stage 1: read

| Part | Content |
|---|---|
| `notion_data_source` | the fields of the API, `properties` as today, `parent` and `database_parent` |
| `notion_data_source_parent` | read and send; `New-NotionParent -Type data_source_id` |
| `Get-NotionDataSource -DataSourceId` | one data source with its columns |
| `Get-NotionDataSource -DatabaseId` | all data sources of a database, one request for the list and one for each; takes `Get-NotionDatabase` from the pipeline |
| `Get-NotionDatabaseEntry -DataSourceId` | own parameter set, same filters and sorting, `POST /data_sources/{id}/query` |
| `New-NotionPage -Parent $dataSource` | creates the page in this data source |
| `Move-NotionPage -DatabaseId` | finds the data source if there is exactly one |
| Relation columns | keep `data_source_id` and send it instead of `database_id`, if a command has just read the column or the caller has set it. A raw answer or saved JSON with both ids sends `database_id`, as in 1.0: a script may have changed it |
| `ConvertTo-NotionObject` | knows `data_source` |
| The error for several data sources | names the ids and `Get-NotionDataSource -DatabaseId` |

`Get-NotionDatabase` on a database with several data sources writes this error. It does not return a database without columns, because a later change could be based on it.

A page read with `Get-NotionPage` has the database as its parent, because that command stays on the old version. A page read from a data source has the data source, so `New-NotionPage -Parent $page.parent` copies it to the same place. A copy into a database with several data sources is refused by Notion.

## Stage 2: write

| Command | Request |
| --- | --- |
| `New-NotionDataSource -DatabaseId -Title -Properties -Icon` | `POST /data_sources`, adds one to a database. Asks first, because the old version then refuses the database for good |
| `Update-NotionDataSource` | `PATCH`: title, icon, columns, trash. A column without a definition is refused, with the same private function as for databases |
| `Remove-NotionDatabaseProperty -DataSourceId` | `PATCH` with `null` for each column. Asks first |
| `Remove-NotionDataSource`, `Restore-NotionDataSource` | `PATCH` with `in_trash` |

Checked against the API:

- A relation column with only a `database_id` is refused with `2025-09-03`. `New-` and `Update-NotionDataSource` find the data source of that database first. For a database with several, `New-NotionRelationDatabaseProperty` has `-DataSourceId`.
- Description, cover and `is_inline` are refused for data sources. They belong to the database.
- `GET /databases/{id}` lists data sources in the trash too, without saying so. `Resolve-NotionDataSource` asks for each of them if there are several.
- For Notion a database keeps "several data sources" even if all but one are in the trash: with `2022-06-28` it stays refused.

`New-NotionDatabase` stays on the old version, so `initial_data_source` is not needed yet. Moving a data source to another database (`parent.database_id`) changes existing views; leave it out until somebody needs it.

## Views

Built for [#90](https://github.com/fasteiner/Notion/issues/90): `Get-`, `New-`, `Update-`, `Remove-NotionView` and `Get-NotionViewEntry`. A view shows one data source, so the commands send the same version as those for data sources. What the API does, checked with an own database:

- The list of views has only ids, each view needs a request of its own.
- A new view needs `data_source_id`. `New-NotionView` finds it if there is exactly one.
- The entries of a view come from a query that Notion keeps for 15 minutes. The first answer is no list (`object = view_query`), and there are only ids: one request for each page. The command deletes the query at the end.
- These are accepted without an error and lost, so the commands refuse them: a sort by a timestamp, an empty `and` or `or`, which clears the filter, and a filter for a dashboard. `type` cannot be changed, it is not offered.
- `this_month` and `this_year` from the guide are refused as a filter.

Left out until somebody needs it: widgets of a dashboard (`view_id`), the type `custom` with its definition, and a linked database on another page (`create_database`).

## Stage 3: change the default version

Only then the existing commands change, and with them the objects that scripts use:

- `Get-NotionDatabase` has no columns, `Update-NotionDatabase` does not change columns.
- `New-NotionDatabase` sends `initial_data_source`.
- `Search-Notion -Type Database` returns data sources.
- The parent of a page is `data_source_id`.
- With `2026-03-11`: `archived` is gone, `after` becomes `position`.

Notion has announced no end of `2022-06-28`. There is no reason to hurry.

## Tests

Each one first fails, then passes:

- The version header: `2025-09-03` for data sources, and `2022-06-28` for the next request of another command.
- Several data sources: the example error of the documentation gives a message with all ids, also with `-ErrorAction Stop`; `Move-NotionPage -DatabaseId` sends nothing.
- A database without a readable data source: nothing is returned, and an error says why.
- A page with the parent `data_source_id`: read, and sent as the parent of a new page without `database_id`.
- A relation column that was read and sent again keeps its target.
- An unknown column type in a data source is kept, and never sent as `null`.
- Live, in an own database: add a second data source, query both, move a page from one to the other, trash everything.

## Sources

[Upgrade guide](https://developers.notion.com/guides/get-started/upgrade-guide-2025-09-03), [questions and answers](https://developers.notion.com/guides/get-started/upgrade-faqs-2025-09-03), [data source](https://developers.notion.com/reference/data-source), [update a data source](https://developers.notion.com/reference/update-a-data-source)
