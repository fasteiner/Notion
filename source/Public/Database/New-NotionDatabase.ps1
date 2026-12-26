function New-NotionDatabase
{
    <#
    .SYNOPSIS
        Creates a new Notion database.

    .DESCRIPTION
        The New-NotionDatabase function creates a database below a page. If one of the values cannot be used,
        the function writes an error and creates nothing.

    .PARAMETER Parent
        The parent of the database: a page or a parent object (see New-NotionParent). Pages can be piped in.

    .PARAMETER Title
        The title of the database: a text or rich text objects. Other plain values, such as a number, become a text.

    .PARAMETER Properties
        The properties (columns) as a hashtable: the name of the property and its definition.
        One of them has to be of the type "title". Without -Properties, the database gets a title property "Name".

    .PARAMETER Description
        The description of the database: a text or rich text objects.

    .PARAMETER Icon
        The icon of the database: an emoji, the URL of an image or an icon object.

    .PARAMETER Cover
        The cover image of the database: the URL of an image or a file object.

    .PARAMETER IsInline
        Shows the database within the content of its page instead of as a page of its own.

    .INPUTS
        [notion_page], [notion_parent]

    .OUTPUTS
        [notion_database]
        The new database. Nothing with -WhatIf, and nothing if the database was not created.

    .EXAMPLE
        $page = Get-NotionPage -PageId "98ad959b-2b6a-4774-80ee-00246fb0ea9b"
        New-NotionDatabase -Parent $page -Title "Grocery List" -Description "What to buy" -IsInline -Properties @{
            Name  = @{ type = "title"; title = @{} }
            Price = @{ type = "number"; number = @{ format = "euro" } }
        }

        Creates a database with two properties within the content of the page.

    .EXAMPLE
        New-NotionDatabase -Parent (New-NotionParent -Type "page_id" -Id $pageId) -Title "Ideas"

        Creates a database that has only the title property "Name".

    .LINK
        https://developers.notion.com/reference/create-a-database
    #>
    [Alias('Add-NotionDatabaseToParent')]
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    [OutputType([notion_database])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, HelpMessage = "The parent of the database: a page or a parent object")]
        [Alias('parent_obj')]
        [object]$Parent,

        [Parameter(Position = 1, HelpMessage = "The title of the database")]
        [object[]]$Title,

        [Parameter(Position = 2, HelpMessage = "The properties of the database")]
        [hashtable]$Properties = @{ Name = @{ type = 'title'; title = @{} } },

        [Parameter(HelpMessage = "The description of the database")]
        [object[]]$Description,

        [Parameter(HelpMessage = "The icon of the database, e.g. an emoji")]
        [object]$Icon,

        [Parameter(HelpMessage = "The cover image of the database, e.g. a URL")]
        [object]$Cover,

        [Parameter(HelpMessage = "Shows the database within the content of its page")]
        [switch]$IsInline
    )

    process
    {
        try
        {
            $database = [notion_database]::new($Parent, $null, $Properties)
            if (-not $database.parent)
            {
                throw "The parent has to be a page or a parent object (see New-NotionParent)."
            }
            if ($database.properties.GetRemovals())
            {
                throw "A new database cannot have a property without a definition: $($database.properties.GetRemovals() -join ', ')"
            }
            $database.is_inline = $IsInline
            $body = $database.ToRequest()
            foreach ($name in 'Title', 'Description')
            {
                $text = @(ConvertTo-NotionTextRequest -Text $PSBoundParameters[$name])
                if ($text)
                {
                    $body[$name.ToLower()] = $text
                }
            }
            if ($Icon)
            {
                $body.icon = ConvertTo-NotionImageRequest -Value $Icon
            }
            if ($Cover)
            {
                $body.cover = ConvertTo-NotionImageRequest -Value $Cover -Cover
            }
        }
        catch
        {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("The database was not created. $($_.Exception.Message)", $_.Exception),
                    'InvalidDatabase', [System.Management.Automation.ErrorCategory]::InvalidArgument, $Parent))
            return
        }
        $skipped = $database.properties.GetSkipped()
        if ($skipped)
        {
            Write-Warning "These properties cannot be created with this module: $(($skipped | Sort-Object) -join ', ')"
        }

        $type = "$($database.parent.type)"
        if (-not $PSCmdlet.ShouldProcess("$type $($database.parent.$type)", "Create database '$(-join $body.title.text.content)'"))
        {
            return
        }
        $response = Invoke-NotionApiCall -method POST -uri "/databases" -body $body
        if ($null -ne $response)
        {
            $result = [notion_database]::ConvertFromObject($response)
            Write-NotionGroupWarning -Property $database.properties -Database $result
            $result
        }
    }
}
