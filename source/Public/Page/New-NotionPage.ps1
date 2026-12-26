function New-NotionPage
{
    <#
    .SYNOPSIS
        Creates a new Notion page.

    .DESCRIPTION
        The New-NotionPage function creates a page below another page, or a new entry in a database.
        Content, icon and cover can be given right away. If one of the values cannot be used, the function
        writes an error and creates nothing.

        Notion takes at most 100 blocks with a new page. Further blocks are added right after it.

    .PARAMETER Parent
        The parent of the page: a page, a database or a parent object (see New-NotionParent).
        Pages and databases can be piped in.

    .PARAMETER Properties
        The properties of the page as a hashtable: the name of the property and its value.
        Below a page only the title is possible, other properties are left out with a warning.

    .PARAMETER Children
        The content of the page: an array of blocks.

    .PARAMETER Icon
        The icon of the page: an emoji, the URL of an image or an icon object (see New-NotionEmoji and New-NotionFile).

    .PARAMETER Cover
        The cover image of the page: the URL of an image or a file object (see New-NotionFile).

    .PARAMETER Title
        The title of the page: a text or rich text objects. It replaces a title given in the properties.

    .INPUTS
        [notion_page], [notion_database], [notion_parent]

    .OUTPUTS
        [notion_page]
        The new page. Nothing with -WhatIf, and nothing if the page was not created.

    .EXAMPLE
        $parent = New-NotionParent -Type "page_id" -Id "12345678-90ab-cdef-1234-567890abcdef"
        New-NotionPage -Parent $parent -Title "Meeting notes" -Icon "https://example.com/icon.png" -Children (New-NotionParagraphBlock -RichText "Agenda")

        Creates a page with an icon and a paragraph below the given page.

    .EXAMPLE
        $database = Get-NotionDatabase -DatabaseId "12345678-90ab-cdef-1234-567890abcdef"
        $database | New-NotionPage -Title "Tuscan kale" -Properties @{ Price = @{ type = "number"; number = 2.5 } }

        Creates an entry in the database.

    .EXAMPLE
        New-NotionPage -Parent $page -Title "Holiday" -Cover "https://www.notion.so/images/page-cover/webb4.jpg" -WhatIf

        Shows what would be created and creates nothing.

    .LINK
        https://developers.notion.com/reference/post-page
    #>
    [Alias('Add-NotionPageToDatabase')]
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    [OutputType([notion_page])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, HelpMessage = "The parent of the page: a page, a database or a parent object")]
        [Alias('parent_obj', 'parent_database')]
        [object]$Parent,

        [Parameter(HelpMessage = "The properties of the page")]
        [hashtable]$Properties = @{},

        [Parameter(HelpMessage = "The blocks of the page")]
        [object[]]$Children = @(),

        [Parameter(HelpMessage = "The icon of the page, e.g. an emoji")]
        [object]$Icon,

        [Parameter(HelpMessage = "The cover image of the page, e.g. a URL")]
        [object]$Cover,

        [Parameter(HelpMessage = "The title of the page. (Replaces the title property if there is one)")]
        [object[]]$Title
    )

    process
    {
        try
        {
            $parentObject = [notion_parent]::ConvertFromObject($Parent)
            if (-not $parentObject)
            {
                throw "The parent has to be a page, a database or a parent object (see New-NotionParent)."
            }
            $body = @{ parent = $parentObject }

            $pageProperties = [notion_pageproperties]::ConvertFromObject($Properties)
            if ($Title)
            {
                # The title property can have any name, but its id is always "title"
                foreach ($name in @($pageProperties.get_Keys()))
                {
                    if ($pageProperties[$name] -is [notion_title_page_property])
                    {
                        $pageProperties.Remove($name)
                    }
                }
                $pageProperties['title'] = [notion_title_page_property]::new([rich_text]::ConvertFromObjects($Title))
            }
            $body.properties = @{}
            $skipped = @()
            foreach ($name in $pageProperties.get_Keys())
            {
                $property = $pageProperties[$name]
                if ($null -eq $property)
                {
                    throw "The property '$name' cannot be used."
                }
                if ($parentObject.type -eq 'page_id' -and $property -isnot [notion_title_page_property])
                {
                    $skipped += $name
                    continue
                }
                $type = "$($property.type)"
                $body.properties[$name] = @{ $type = $property.$type } | Remove-NullValuesFromObject
            }
            if ($skipped)
            {
                Write-Warning "A page below a page has only a title. Left out: $(($skipped | Sort-Object) -join ', ')"
            }

            if ($Icon)
            {
                $iconObject = [notion_icon]::ConvertFromObject($Icon)
                if (-not $iconObject)
                {
                    throw "The icon cannot be used."
                }
                $body.icon = $iconObject | Remove-NullValuesFromObject
            }
            if ($Cover)
            {
                $coverObject = $Cover -is [string] ? [notion_external_file]::new($Cover) : [notion_file]::ConvertFromObject($Cover)
                if (-not $coverObject)
                {
                    throw "The cover cannot be used."
                }
                $body.cover = $coverObject | Remove-NullValuesFromObject
            }

            [notion_block[]]$blocks = foreach ($child in $Children)
            {
                $block = $child -is [notion_block] ? $child : [notion_block]::ConvertFromObject($child)
                if (-not $block)
                {
                    throw "One of the children is not a block."
                }
                $block
            }
            if ($blocks)
            {
                $body.children = @(ConvertTo-NotionBlockRequest -Block ($blocks | Select-Object -First 100))
            }
        }
        catch
        {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("The page was not created. $($_.Exception.Message)", $_.Exception),
                    'InvalidPage', [System.Management.Automation.ErrorCategory]::InvalidArgument, $Parent))
            return
        }

        $target = "$($parentObject.type) $($parentObject."$($parentObject.type)")"
        if (-not $PSCmdlet.ShouldProcess($target, "Create page '$(-join $pageProperties['title'].title.plain_text)'"))
        {
            return
        }
        $response = Invoke-NotionApiCall -method POST -uri "/pages" -body $body
        if ($null -eq $response)
        {
            return
        }
        if ($blocks.Count -gt 100)
        {
            $null = Add-NotionBlockToPage -pageID $response.id -Block ($blocks | Select-Object -Skip 100)
        }
        [notion_page]::ConvertFromObject($response)
    }
}
