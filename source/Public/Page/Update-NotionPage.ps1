function Update-NotionPage
{
    <#
    .SYNOPSIS
        Changes a Notion page.

    .DESCRIPTION
        The Update-NotionPage function changes the title, the properties, the icon or the cover of a page.
        It can also lock a page, erase its content and move it to the trash or back.
        Only what is given is changed.

    .PARAMETER PageId
        The ID of the page to change. IDs and pages can be piped in.

    .PARAMETER Title
        The new title: a text or rich text objects. Other plain values, such as a number, become a text.
        An empty text clears the title, $null changes nothing.

    .PARAMETER Properties
        The new values as a hashtable: the name of the property and its value. A value of $null in the field of
        its type clears the property, for example @{ Price = @{ type = "number"; number = $null } }.
        Properties that only Notion can set are left out.

        An empty list or $null in the field clears the property, also a relation, people, files, a text or a date.
        A command that fails or finds nothing also gives $null: read the value first with -ErrorAction Stop and check it.

    .PARAMETER InTrash
        $true moves the page to the trash after a confirmation, $false brings it back.
        For Notion, this is the same as archiving.

    .PARAMETER IsLocked
        $true locks the page, $false unlocks it. A locked page cannot be edited in the Notion app,
        changes with this module still work.

    .PARAMETER EraseContent
        Deletes all blocks of the page after a confirmation. The module cannot bring them back.

    .PARAMETER Icon
        The new icon: an emoji, the URL of an image or an icon object. $null removes the icon.
        A command that fails or finds nothing also gives $null: read the value first with -ErrorAction Stop and check it.

    .PARAMETER Cover
        The new cover: the URL of an image or a file object. $null removes the cover.
        A command that fails or finds nothing also gives $null: read the value first with -ErrorAction Stop and check it.

    .PARAMETER Template
        Applies a template: "default" for the default template of the database, the id of a template, or a template
        from Get-NotionTemplate. Its content and its properties are added to the page. With -EraseContent it replaces the content.
        Notion fills in the page in the background: the returned page does not have the content of the template yet.
        Notion does not report when this fails. If the content is missing, look with Get-NotionBlockChildren before you apply
        the template again: content that was already copied would be there twice.

    .PARAMETER TemplateTimeZone
        The time zone for @now and @today in the template, for example "Europe/Vienna". Without it, Notion uses the time
        zone of the user of the token, or UTC for an internal integration.

    .PARAMETER Silent
        Nobody gets a notification about the change, not even people who are mentioned or added to a people property.
        Automations and reminders still run.

    .INPUTS
        [notion_page], [string]

    .OUTPUTS
        [notion_page]
        The changed page. Nothing with -WhatIf, and nothing if the request failed.

    .EXAMPLE
        Update-NotionPage -PageId $pageId -Title "New title" -Properties @{ Price = @{ type = "number"; number = 2.5 } }

        Changes the title and one property.

    .EXAMPLE
        $filter = New-NotionFilter -Property "Name" -Type title -Operator equals -Value "Kitchen"
        $entry = Get-NotionDatabaseEntry -DatabaseId $databaseId -Filter $filter -ErrorAction Stop
        if (-not $entry) { throw "There is no entry with this name." }
        Update-NotionPage -PageId $pageId -Properties @{ Project = @{ relation = @($entry) } }

        Links the page to an entry of another database. Without the check, the relation would be cleared if the entry does
        not exist.

    .EXAMPLE
        Get-NotionPage -PageId $pageId | Update-NotionPage -Icon $null -Cover $null -IsLocked $true

        Removes icon and cover of the piped page and locks it.

    .EXAMPLE
        Update-NotionPage -PageId $pageId -EraseContent -Confirm:$false

        Deletes the content of the page without asking.

    .EXAMPLE
        $template = Get-NotionTemplate -DatabaseId $databaseId -Name "Bug report"
        Update-NotionPage -PageId $pageId -Template $template

        Adds the content of a template to the page.

    .EXAMPLE
        Update-NotionPage -PageId $pageId -Title "New title" -Silent

        Changes the title, and nobody is notified.

    .LINK
        https://developers.notion.com/reference/patch-page
    #>
    [Alias('Update-NotionPageProperty')]
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    [OutputType([notion_page])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the page to change")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string]$PageId,

        [Parameter(HelpMessage = "The new title of the page")]
        [AllowNull()]
        [AllowEmptyString()]
        [AllowEmptyCollection()]
        [object[]]$Title,

        [Parameter(HelpMessage = "The new values of the properties")]
        [hashtable]$Properties = @{},

        [Parameter(HelpMessage = "True moves the page to the trash, false brings it back")]
        [Alias('in_trash', 'archived')]
        [bool]$InTrash,

        [Parameter(HelpMessage = "True locks the page, false unlocks it")]
        [bool]$IsLocked,

        [Parameter(HelpMessage = "Deletes all blocks of the page")]
        [switch]$EraseContent,

        [Parameter(HelpMessage = "The new icon, null removes the icon")]
        [AllowNull()]
        [object]$Icon,

        [Parameter(HelpMessage = "The new cover, null removes the cover")]
        [AllowNull()]
        [object]$Cover,

        [Parameter(HelpMessage = "The template: default, an id or a template object")]
        [AllowNull()]
        [object]$Template,

        [Parameter(HelpMessage = "The time zone for dates in the template")]
        [ValidateNotNullOrEmpty()]
        [string]$TemplateTimeZone,

        [Parameter(HelpMessage = "Nobody gets a notification about the change")]
        [switch]$Silent
    )

    begin
    {
        # "Yes to All" counts for all pages of the pipeline
        $eraseAnswer = @{}
        $trashAnswer = @{}
    }
    process
    {
        try
        {
            $values = @{}
            foreach ($name in 'Properties', 'Title', 'Icon', 'Cover')
            {
                if ($PSBoundParameters.ContainsKey($name))
                {
                    $values[$name] = $PSBoundParameters[$name]
                }
            }
            $body = ConvertTo-NotionPageRequest @values
            if ($PSBoundParameters.ContainsKey('Template'))
            {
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
                    [System.ArgumentException]::new("The page $PageId was not changed. $($_.Exception.Message)", $_.Exception),
                    'InvalidPage', [System.Management.Automation.ErrorCategory]::InvalidArgument, $PageId))
            return
        }
        if ($PSBoundParameters.ContainsKey('IsLocked'))
        {
            $body.is_locked = $IsLocked
        }
        if ($PSBoundParameters.ContainsKey('InTrash'))
        {
            $body.in_trash = $InTrash
        }
        if ($EraseContent)
        {
            $body.erase_content = $true
        }

        if ($body.Count -eq 0)
        {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("There is nothing to change for the page $PageId."),
                    'NothingToChange', [System.Management.Automation.ErrorCategory]::InvalidArgument, $PageId))
            return
        }

        $target = "Page $PageId"
        if ($body.erase_content -and -not (Confirm-NotionHighImpact -Cmdlet $PSCmdlet -Target $target -Action 'Delete all blocks' -Answer $eraseAnswer))
        {
            return
        }
        if ($body.in_trash -and -not (Confirm-NotionHighImpact -Cmdlet $PSCmdlet -Target $target -Action 'Move to trash' -Answer $trashAnswer))
        {
            return
        }
        $changes = ($body.Keys.Where({ $_ -ne 'erase_content' -and -not ($_ -eq 'in_trash' -and $InTrash) }) | Sort-Object) -join ', '
        if ($changes -and -not $PSCmdlet.ShouldProcess($target, "Change $changes"))
        {
            return
        }
        if ($Silent)
        {
            $body.notifications = @{ mode = 'silent' }
        }
        $response = Invoke-NotionApiCall -method PATCH -uri "/pages/$PageId" -body $body
        if ($null -ne $response)
        {
            if ($body.template)
            {
                Write-Verbose "Notion applies the template in the background. The content of the page follows in a few seconds."
            }
            [notion_page]::ConvertFromObject($response)
        }
    }
}
