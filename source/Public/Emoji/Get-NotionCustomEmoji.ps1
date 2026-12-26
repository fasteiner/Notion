function Get-NotionCustomEmoji
{
    <#
    .SYNOPSIS
        Gets the custom emojis of the workspace.

    .DESCRIPTION
        Get-NotionCustomEmoji lists the emojis that were uploaded to the workspace through the
        `/v1/custom_emojis` endpoint. The result can be used wherever a Notion object takes an icon.

    .PARAMETER Name
        The exact name of the custom emoji. Returns all custom emojis if omitted. A name that does not exist is
        an error. Names from the pipeline that do exist are still returned.

    .EXAMPLE
        Get-NotionCustomEmoji

        Lists all custom emojis of the workspace.

    .EXAMPLE
        $icon = Get-NotionCustomEmoji -Name 'bufo' -ErrorAction Stop
        $parent = New-NotionParent -Type 'page_id' -Id 'd5f1d1a5-7b16-4c2a-a2a6-7d43574a1787'
        New-NotionPage -Parent $parent -Title 'My page' -Icon $icon

        Creates a page with the custom emoji "bufo" as its icon.
        -ErrorAction Stop makes sure that no page is created without the icon.

    .OUTPUTS
        notion_custom_emoji

    .LINK
        https://developers.notion.com/reference/list-custom-emojis
    #>
    [CmdletBinding()]
    [OutputType([notion_custom_emoji])]
    param (
        [Parameter(Position = 0, ValueFromPipeline = $true, HelpMessage = 'The exact name of the custom emoji.')]
        [ValidateNotNullOrEmpty()]
        [string]$Name
    )

    process
    {
        $query = $Name ? @{ name = $Name } : @{}
        # The whole answer: it is empty only when the request failed, and Invoke-NotionApiCall wrote that error
        $answer = Invoke-NotionApiCall -Uri '/custom_emojis' -Method GET -QueryParameter $query -Raw
        if ($null -eq $answer)
        {
            return
        }
        if ($Name -and -not $answer.results)
        {
            $problem = [System.Management.Automation.ErrorRecord]::new(
                [System.Management.Automation.ItemNotFoundException]::new("There is no custom emoji with the name '$Name' in this workspace. Get-NotionCustomEmoji without a name lists all."),
                'CustomEmojiNotFound', [System.Management.Automation.ErrorCategory]::ObjectNotFound, $Name)
            if (-not $MyInvocation.ExpectingInput)
            {
                # Ends the statement of the caller, too. Else -Icon (Get-NotionCustomEmoji ...) would go on with $null,
                # and that removes the icon.
                $PSCmdlet.ThrowTerminatingError($problem)
            }
            # The other names from the pipeline are still looked up
            $PSCmdlet.WriteError($problem)
            return
        }
        foreach ($emoji in $answer.results)
        {
            [notion_custom_emoji]::ConvertFromObject($emoji)
        }
    }
}
