function New-NotionPage
{
    <#
    .SYNOPSIS
        Creates a new Notion page.

    .DESCRIPTION
        The New-NotionPage function creates a page below another page, or a new entry in a database.
        Content, icon and cover can be given right away. If one of the values cannot be used, the function
        writes an error and creates nothing.

        Notion takes at most 100 blocks with a new page, and as many inside each of them. What is beyond that, for
        example more rows of a table, is added right after it. If that fails, the page is returned, and an error says
        what is missing.

    .PARAMETER Parent
        The parent of the page: a page, a database, a data source or a parent object (see New-NotionParent).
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
        The title of the page: a text or rich text objects. Other plain values, such as a number, become a text.
        It replaces a title given in the properties.

    .PARAMETER Template
        Creates the page from a template: "default" for the default template of the database, the id of a template, or
        a template from Get-NotionTemplate. It cannot be used together with -Children.
        Notion fills in the page in the background: the returned page does not have the content of the template yet.
        Notion does not report when this fails. If the content is missing, look with Get-NotionBlockChildren before you apply
        the template again: content that was already copied would be there twice.

    .PARAMETER TemplateTimeZone
        The time zone for @now and @today in the template, for example "Europe/Vienna". Without it, Notion uses the time
        zone of the user of the token, or UTC for an internal integration.

    .PARAMETER Silent
        Nobody gets a notification about the new page, not even people who are mentioned or added to a people property.
        Automations and reminders still run.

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
        Get-NotionPage -PageId $pageId | New-NotionPage -Title "Holiday" -Cover "https://www.notion.so/images/page-cover/webb4.jpg" -WhatIf

        Shows what would be created and creates nothing.

    .EXAMPLE
        Get-NotionDatabase -DatabaseId $databaseId | New-NotionPage -Title "Weekly report" -Template "default" -TemplateTimeZone "Europe/Vienna"

        Creates an entry from the default template of the database.

    .LINK
        https://developers.notion.com/reference/post-page
    #>
    [Alias('Add-NotionPageToDatabase')]
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    [OutputType([notion_page])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, HelpMessage = "The parent of the page: a page, a database, a data source or a parent object")]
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
        [AllowEmptyString()]
        [object[]]$Title,

        [Parameter(HelpMessage = "The template: default, an id or a template object")]
        [AllowNull()]
        [object]$Template,

        [Parameter(HelpMessage = "The time zone for dates in the template")]
        [ValidateNotNullOrEmpty()]
        [string]$TemplateTimeZone,

        [Parameter(HelpMessage = "Nobody gets a notification about the new page")]
        [switch]$Silent
    )

    process
    {
        $parts = @()
        try
        {
            $parentObject = [notion_parent]::ConvertFromObject($Parent)
            if (-not $parentObject)
            {
                throw "The parent has to be a page, a database, a data source or a parent object (see New-NotionParent)."
            }
            $values = @{ TitleOnly = $parentObject.type -eq 'page_id' }
            foreach ($name in 'Properties', 'Title', 'Icon', 'Cover')
            {
                if ($null -ne $PSBoundParameters[$name])
                {
                    $values[$name] = $PSBoundParameters[$name]
                }
            }
            $body = ConvertTo-NotionPageRequest @values
            # Notion answers with the data source as the parent only with the version of data sources
            $isDataSource = $parentObject -is [notion_data_source_parent]
            $body.parent = $parentObject.ToRequest()
            $body.properties ??= @{}
            if ($Silent)
            {
                $body.notifications = @{ mode = 'silent' }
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
                $requests = @(ConvertTo-NotionBlockRequest -Block $blocks)
                if ($requests)
                {
                    $parts = @(Group-NotionBlockRequest -Block $requests)
                    $body.children = $parts[0].Blocks.ToArray()
                }
            }
            if ($PSBoundParameters.ContainsKey('Template'))
            {
                if ($blocks)
                {
                    throw "-Children cannot be used together with -Template, the content comes from the template."
                }
                $body.template = ConvertTo-NotionTemplateRequest -Value $Template -TimeZone $TemplateTimeZone
            }
            elseif ($TemplateTimeZone)
            {
                throw "-TemplateTimeZone needs -Template."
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
        if (-not $PSCmdlet.ShouldProcess($target, "Create page"))
        {
            return
        }
        $version = $isDataSource ? @{ APIVersion = $script:NotionDataSourceVersion } : @{}
        $response = Invoke-NotionApiCall -method POST -uri "/pages" -body $body @version
        if ($null -eq $response)
        {
            return
        }
        if ($body.template)
        {
            Write-Verbose "Notion applies the template in the background. The content of the page follows in a few seconds."
        }
        # First the page, so the caller has it even if adding the other blocks fails
        [notion_page]::ConvertFromObject($response)
        if ($parts.Count -gt 1 -or $parts.Later.Count -gt 0)
        {
            $options = $Silent ? @{ notifications = $body.notifications } : @{}
            $result = Send-NotionBlockRequest -ParentId $response.id -Rest $parts -Option $options
            if ($result.Problem)
            {
                Write-Error -Message ("$($result.Problem) $($result.Cause)".Trim()) -Category WriteError -TargetObject $response.id -RecommendedAction 'Solve the problem and add only the missing blocks with Add-NotionBlock.'
            }
        }
    }
}
