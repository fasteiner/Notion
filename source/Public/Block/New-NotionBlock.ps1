function New-NotionBlock
{
    <#
    .SYNOPSIS
        Creates a new Notion block of the given type.

    .DESCRIPTION
        One command for all block types: the switch selects the type, the other parameters fill the block.
        The block is created by the command of its type (for example New-NotionParagraphBlock).
        Without further parameters most types return an empty block.

    .PARAMETER bookmark
        Creates a block of the type bookmark.

    .PARAMETER breadcrumb
        Creates a block of the type breadcrumb.

    .PARAMETER bulleted_list_item
        Creates a block of the type bulleted_list_item.

    .PARAMETER callout
        Creates a block of the type callout.

    .PARAMETER child_database
        Creates a block of the type child_database.

    .PARAMETER child_page
        Creates a block of the type child_page.

    .PARAMETER code
        Creates a block of the type code.

    .PARAMETER column
        Creates a block of the type column.

    .PARAMETER column_list
        Creates a block of the type column_list.

    .PARAMETER divider
        Creates a block of the type divider.

    .PARAMETER embed
        Creates a block of the type embed.

    .PARAMETER equation
        Creates a block of the type equation.

    .PARAMETER file
        Creates a block of the type file.

    .PARAMETER heading_1
        Creates a block of the type heading_1.

    .PARAMETER heading_2
        Creates a block of the type heading_2.

    .PARAMETER heading_3
        Creates a block of the type heading_3.

    .PARAMETER image
        Creates a block of the type image.

    .PARAMETER numbered_list_item
        Creates a block of the type numbered_list_item.

    .PARAMETER paragraph
        Creates a block of the type paragraph.

    .PARAMETER pdf
        Creates a block of the type pdf.

    .PARAMETER quote
        Creates a block of the type quote.

    .PARAMETER synced_block
        Creates a block of the type synced_block.

    .PARAMETER table
        Creates a block of the type table.

    .PARAMETER table_of_contents
        Creates a block of the type table_of_contents.

    .PARAMETER table_row
        Creates a block of the type table_row.

    .PARAMETER to_do
        Creates a block of the type to_do.

    .PARAMETER toggle
        Creates a block of the type toggle.

    .PARAMETER video
        Creates a block of the type video.

    .PARAMETER link_preview
        Not possible: the API or this module cannot create blocks of the type link_preview, an error is written.

    .PARAMETER link_to_page
        Not possible: the API or this module cannot create blocks of the type link_to_page, an error is written.

    .PARAMETER template
        Not possible: the API or this module cannot create blocks of the type template, an error is written.

    .PARAMETER unsupported
        Not possible: the API or this module cannot create blocks of the type unsupported, an error is written.

    .PARAMETER Text
        The text of the block: a string or rich text objects (see New-NotionRichText).

    .PARAMETER Color
        The color of the block.

    .PARAMETER Url
        The URL the block points to.

    .PARAMETER Caption
        The caption of the block: a string or rich text objects.

    .PARAMETER Name
        The name of the file.

    .PARAMETER Icon
        The icon of a callout: an emoji, the URL of an image or an icon object.

    .PARAMETER Language
        The programming language of a code block. Defaults to "plain text".

    .PARAMETER Expression
        The KaTeX compatible string of an equation.

    .PARAMETER Title
        The title of a child page or child database.

    .PARAMETER Children
        The blocks of a column, or the columns of a column list.

    .PARAMETER TableData
        The data of a table (see New-NotionTableBlock).

    .PARAMETER CellData
        The cells of a table row.

    .PARAMETER Checked
        The to-do is done.

    .EXAMPLE
        New-NotionBlock -paragraph -Text "Hello, Notion!" -Color blue

        Creates a paragraph with a blue text.

    .EXAMPLE
        New-NotionBlock -to_do -Text "Buy milk" -Checked

        Creates a to-do that is done.

    .EXAMPLE
        $left = New-NotionBlock -column -Children (New-NotionBlock -paragraph -Text "left")
        $right = New-NotionBlock -column -Children (New-NotionBlock -paragraph -Text "right")
        New-NotionBlock -column_list -Children $left, $right

        Creates two columns side by side.

    .OUTPUTS
        notion_block

    .LINK
        https://developers.notion.com/reference/block
    #>
    [CmdletBinding(DefaultParameterSetName = 'paragraph')]
    [OutputType([notion_block])]
    param (
        [Parameter(ParameterSetName = 'bookmark', Mandatory = $true)]
        [switch]$bookmark,

        [Parameter(ParameterSetName = 'breadcrumb', Mandatory = $true)]
        [switch]$breadcrumb,

        [Parameter(ParameterSetName = 'bulleted_list_item', Mandatory = $true)]
        [switch]$bulleted_list_item,

        [Parameter(ParameterSetName = 'callout', Mandatory = $true)]
        [switch]$callout,

        [Parameter(ParameterSetName = 'child_database', Mandatory = $true)]
        [switch]$child_database,

        [Parameter(ParameterSetName = 'child_page', Mandatory = $true)]
        [switch]$child_page,

        [Parameter(ParameterSetName = 'code', Mandatory = $true)]
        [switch]$code,

        [Parameter(ParameterSetName = 'column', Mandatory = $true)]
        [switch]$column,

        [Parameter(ParameterSetName = 'column_list', Mandatory = $true)]
        [switch]$column_list,

        [Parameter(ParameterSetName = 'divider', Mandatory = $true)]
        [switch]$divider,

        [Parameter(ParameterSetName = 'embed', Mandatory = $true)]
        [switch]$embed,

        [Parameter(ParameterSetName = 'equation', Mandatory = $true)]
        [switch]$equation,

        [Parameter(ParameterSetName = 'file', Mandatory = $true)]
        [switch]$file,

        [Parameter(ParameterSetName = 'heading_1', Mandatory = $true)]
        [switch]$heading_1,

        [Parameter(ParameterSetName = 'heading_2', Mandatory = $true)]
        [switch]$heading_2,

        [Parameter(ParameterSetName = 'heading_3', Mandatory = $true)]
        [switch]$heading_3,

        [Parameter(ParameterSetName = 'image', Mandatory = $true)]
        [switch]$image,

        [Parameter(ParameterSetName = 'link_preview', Mandatory = $true)]
        [switch]$link_preview,

        [Parameter(ParameterSetName = 'link_to_page', Mandatory = $true)]
        [switch]$link_to_page,

        [Parameter(ParameterSetName = 'numbered_list_item', Mandatory = $true)]
        [switch]$numbered_list_item,

        [Parameter(ParameterSetName = 'paragraph', Mandatory = $true)]
        [switch]$paragraph,

        [Parameter(ParameterSetName = 'pdf', Mandatory = $true)]
        [switch]$pdf,

        [Parameter(ParameterSetName = 'quote', Mandatory = $true)]
        [switch]$quote,

        [Parameter(ParameterSetName = 'synced_block', Mandatory = $true)]
        [switch]$synced_block,

        [Parameter(ParameterSetName = 'table', Mandatory = $true)]
        [switch]$table,

        [Parameter(ParameterSetName = 'table_of_contents', Mandatory = $true)]
        [switch]$table_of_contents,

        [Parameter(ParameterSetName = 'table_row', Mandatory = $true)]
        [switch]$table_row,

        [Parameter(ParameterSetName = 'template', Mandatory = $true)]
        [switch]$template,

        [Parameter(ParameterSetName = 'to_do', Mandatory = $true)]
        [switch]$to_do,

        [Parameter(ParameterSetName = 'toggle', Mandatory = $true)]
        [switch]$toggle,

        [Parameter(ParameterSetName = 'unsupported', Mandatory = $true)]
        [switch]$unsupported,

        [Parameter(ParameterSetName = 'video', Mandatory = $true)]
        [switch]$video,

        [Parameter(ParameterSetName = 'bulleted_list_item', Mandatory = $true, HelpMessage = 'Text of the block: a string or rich text objects')]
        [Parameter(ParameterSetName = 'callout', HelpMessage = 'Text of the block: a string or rich text objects')]
        [Parameter(ParameterSetName = 'code', HelpMessage = 'Text of the block: a string or rich text objects')]
        [Parameter(ParameterSetName = 'heading_1', HelpMessage = 'Text of the block: a string or rich text objects')]
        [Parameter(ParameterSetName = 'heading_2', HelpMessage = 'Text of the block: a string or rich text objects')]
        [Parameter(ParameterSetName = 'heading_3', HelpMessage = 'Text of the block: a string or rich text objects')]
        [Parameter(ParameterSetName = 'numbered_list_item', HelpMessage = 'Text of the block: a string or rich text objects')]
        [Parameter(ParameterSetName = 'paragraph', HelpMessage = 'Text of the block: a string or rich text objects')]
        [Parameter(ParameterSetName = 'quote', HelpMessage = 'Text of the block: a string or rich text objects')]
        [Parameter(ParameterSetName = 'to_do', HelpMessage = 'Text of the block: a string or rich text objects')]
        [Parameter(ParameterSetName = 'toggle', HelpMessage = 'Text of the block: a string or rich text objects')]
        [object]$Text,

        [Parameter(ParameterSetName = 'bulleted_list_item', HelpMessage = 'Color of the block')]
        [Parameter(ParameterSetName = 'callout', HelpMessage = 'Color of the block')]
        [Parameter(ParameterSetName = 'heading_1', HelpMessage = 'Color of the block')]
        [Parameter(ParameterSetName = 'heading_2', HelpMessage = 'Color of the block')]
        [Parameter(ParameterSetName = 'heading_3', HelpMessage = 'Color of the block')]
        [Parameter(ParameterSetName = 'numbered_list_item', HelpMessage = 'Color of the block')]
        [Parameter(ParameterSetName = 'paragraph', HelpMessage = 'Color of the block')]
        [Parameter(ParameterSetName = 'quote', HelpMessage = 'Color of the block')]
        [Parameter(ParameterSetName = 'to_do', HelpMessage = 'Color of the block')]
        [Parameter(ParameterSetName = 'toggle', HelpMessage = 'Color of the block')]
        [Parameter(ParameterSetName = 'table_of_contents', HelpMessage = 'Color of the block')]
        [notion_color]$Color,

        [Parameter(ParameterSetName = 'bookmark', Mandatory = $true, HelpMessage = 'URL the block points to')]
        [Parameter(ParameterSetName = 'embed', HelpMessage = 'URL the block points to')]
        [Parameter(ParameterSetName = 'file', HelpMessage = 'URL the block points to')]
        [Parameter(ParameterSetName = 'image', HelpMessage = 'URL the block points to')]
        [Parameter(ParameterSetName = 'pdf', HelpMessage = 'URL the block points to')]
        [Parameter(ParameterSetName = 'video', HelpMessage = 'URL the block points to')]
        [string]$Url,

        [Parameter(ParameterSetName = 'bookmark', HelpMessage = 'Caption of the block: a string or rich text objects')]
        [Parameter(ParameterSetName = 'embed', HelpMessage = 'Caption of the block: a string or rich text objects')]
        [Parameter(ParameterSetName = 'code', HelpMessage = 'Caption of the block: a string or rich text objects')]
        [Parameter(ParameterSetName = 'file', HelpMessage = 'Caption of the block: a string or rich text objects')]
        [Parameter(ParameterSetName = 'image', HelpMessage = 'Caption of the block: a string or rich text objects')]
        [Parameter(ParameterSetName = 'pdf', HelpMessage = 'Caption of the block: a string or rich text objects')]
        [Parameter(ParameterSetName = 'video', HelpMessage = 'Caption of the block: a string or rich text objects')]
        [object]$Caption,

        [Parameter(ParameterSetName = 'file', HelpMessage = 'Name of the file')]
        [string]$Name,

        [Parameter(ParameterSetName = 'callout', HelpMessage = 'Emoji, URL of an image or icon object')]
        [object]$Icon,

        [Parameter(ParameterSetName = 'code', HelpMessage = 'Programming language of the code')]
        [string]$Language,

        [Parameter(ParameterSetName = 'equation', HelpMessage = 'KaTeX compatible string')]
        [string]$Expression,

        [Parameter(ParameterSetName = 'child_database', HelpMessage = 'Title of the child page or database')]
        [Parameter(ParameterSetName = 'child_page', HelpMessage = 'Title of the child page or database')]
        [string]$Title,

        [Parameter(ParameterSetName = 'column', HelpMessage = 'Blocks of the column or columns of the column list')]
        [Parameter(ParameterSetName = 'column_list', HelpMessage = 'Blocks of the column or columns of the column list')]
        [object[]]$Children,

        [Parameter(ParameterSetName = 'table', HelpMessage = 'Data of the table, see New-NotionTableBlock')]
        [object]$TableData,

        [Parameter(ParameterSetName = 'table_row', HelpMessage = 'Cells of the table row')]
        [object[]]$CellData,

        [Parameter(ParameterSetName = 'to_do', HelpMessage = 'The to-do is done')]
        [switch]$Checked
    )

    $type = $PSCmdlet.ParameterSetName
    # Everything but the switch of the type is passed on to the command of the type
    $arguments = @{}
    foreach ($key in $PSBoundParameters.Keys)
    {
        if ($key -ne $type -and $key -notin [System.Management.Automation.PSCmdlet]::CommonParameters)
        {
            $arguments[$key] = $PSBoundParameters[$key]
        }
    }
    # Most commands call the text "RichText"
    if ($type -in @("bulleted_list_item", "callout", "numbered_list_item", "paragraph", "quote", "toggle") -and $arguments.ContainsKey("Text"))
    {
        $arguments["RichText"] = $arguments["Text"]
        $arguments.Remove("Text")
    }

    switch ($type)
    {
        "bookmark" { return New-NotionBookmarkBlock @arguments }
        "breadcrumb" { return New-NotionBreadcrumbBlock }
        "bulleted_list_item" { return New-NotionBulletedListItemBlock @arguments }
        "callout" { return New-NotionCalloutBlock @arguments }
        "child_database" { return New-NotionChildDatabaseBlock @arguments }
        "child_page" { return New-NotionChildPageBlock @arguments }
        "code" { return New-NotionCodeBlock @arguments }
        "column" { return New-NotionColumnBlock @arguments }
        "column_list" { return New-NotionColumnListBlock @arguments }
        "divider" { return New-NotionDividerBlock }
        "embed" { return New-NotionEmbedBlock @arguments }
        "equation" { return New-NotionEquationBlock @arguments }
        { $_ -in @("file", "image", "pdf", "video") }
        {
            $media = $arguments.Count -gt 0 ? [notion_file]::Create("external", $Name, $Caption, $Url, $null) : $null
            switch ($type)
            {
                "file" { return [notion_file_block]::new($media) }
                "image" { return [notion_image_block]::new($media) }
                "pdf" { return [notion_PDF_block]::new($media) }
                "video" { return [notion_video_block]::ConvertFromObject(@{ video = $media }) }
            }
        }
        { $_ -in @("heading_1", "heading_2", "heading_3") }
        {
            if (-not $arguments.ContainsKey("Text"))
            {
                $arguments["Text"] = @()
            }
            return New-NotionHeadingBlock @arguments -Level ([int]$type.Substring(8))
        }
        "link_preview" { return New-NotionLinkPreviewBlock }
        "numbered_list_item" { return New-NotionNumberedListItemBlock @arguments }
        "paragraph" { return New-NotionParagraphBlock @arguments }
        "quote" { return New-NotionQuoteBlock @arguments }
        "synced_block" { return New-NotionSyncedBlock }
        "table"
        {
            if ($arguments.Count -eq 0)
            {
                return New-NotionTableBlock -empty_table
            }
            return New-NotionTableBlock @arguments
        }
        "table_of_contents" { return New-NotionTableOfContentsBlock @arguments }
        "table_row" { return New-NotionTableRowBlock @arguments }
        "to_do" { return [notion_to_do_block]::new($Text, $Checked, ($Color ?? "default")) }
        "toggle" { return New-NotionToggleBlock @arguments }
        default
        {
            Write-Error "Blocks of the type `"$type`" cannot be created." -Category NotImplemented -RecommendedAction "Use one of the other block types."
        }
    }
}
