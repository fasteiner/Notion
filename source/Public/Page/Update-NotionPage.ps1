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
        The ID of the page to change. Pages can be piped in.

    .PARAMETER Title
        The new title: a text or rich text objects. An empty text clears the title.

    .PARAMETER Properties
        The new values as a hashtable: the name of the property and its value. A value of $null in the field of
        its type clears the property, for example @{ Price = @{ type = "number"; number = $null } }.
        Properties that only Notion can set are left out.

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

    .PARAMETER Cover
        The new cover: the URL of an image or a file object. $null removes the cover.

    .INPUTS
        [notion_page]

    .OUTPUTS
        [notion_page]
        The changed page. Nothing with -WhatIf, and nothing if the request failed.

    .EXAMPLE
        Update-NotionPage -PageId $id -Title "New title" -Properties @{ Price = @{ type = "number"; number = 2.5 } }

        Changes the title and one property.

    .EXAMPLE
        Get-NotionPage -PageId $id | Update-NotionPage -Icon $null -Cover $null -IsLocked $true

        Removes icon and cover of the piped page and locks it.

    .EXAMPLE
        Update-NotionPage -PageId $id -EraseContent -Confirm:$false

        Deletes the content of the page without asking.

    .LINK
        https://developers.notion.com/reference/patch-page
    #>
    [Alias('Update-NotionPageProperty')]
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    [OutputType([notion_page])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipelineByPropertyName = $true, HelpMessage = "The ID of the page to change")]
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
        [object]$Cover
    )

    process
    {
        $body = @{}
        try
        {
            $pageProperties = [notion_pageproperties]::ConvertFromObject($Properties)
            $request = $pageProperties.ToRequest()
            $skipped = $pageProperties.GetSkipped()
            if ($PSBoundParameters.ContainsKey('Title'))
            {
                # The title property can have any name, but its id is always "title"
                foreach ($entry in $pageProperties.GetEnumerator())
                {
                    if ($entry.Value -is [notion_title_page_property])
                    {
                        $request.Remove($entry.Key)
                        $skipped = $skipped.Where({ $_ -cne $entry.Key })
                    }
                }
                $request['title'] = [notion_title_page_property]::new($Title.Where({ $_ })).ToRequest()
            }
            if ($request.get_Count() -gt 0)
            {
                $body.properties = $request
            }
            if ($skipped)
            {
                Write-Warning "These properties cannot be changed with this module: $(($skipped | Sort-Object) -join ', ')"
            }

            if ($PSBoundParameters.ContainsKey('Icon'))
            {
                $iconObject = [notion_icon]::ConvertFromObject($Icon)
                if ($null -ne $Icon -and $null -eq $iconObject)
                {
                    throw "The icon cannot be used."
                }
                $body.icon = $iconObject ? ($iconObject | Remove-NullValuesFromObject) : $null
            }
            if ($PSBoundParameters.ContainsKey('Cover'))
            {
                $coverObject = $Cover -is [string] ? [notion_external_file]::new($Cover) : [notion_file]::ConvertFromObject($Cover)
                if ($null -ne $Cover -and $null -eq $coverObject)
                {
                    throw "The cover cannot be used."
                }
                $body.cover = $coverObject ? ($coverObject | Remove-NullValuesFromObject) : $null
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
        $action = "Change $(($body.Keys | Sort-Object) -join ', ')"
        $confirmed = ($body.in_trash -or $body.erase_content) ? (Confirm-NotionHighImpact -Target $target -Action $action) : $PSCmdlet.ShouldProcess($target, $action)
        if (-not $confirmed)
        {
            return
        }
        $response = Invoke-NotionApiCall -method PATCH -uri "/pages/$PageId" -body $body
        if ($null -ne $response)
        {
            [notion_page]::ConvertFromObject($response)
        }
    }
}
