function New-NotionRichTextMention
{
    <#
    .SYNOPSIS
        Creates a Notion rich text object that mentions a person, a page, a database or a date.

    .DESCRIPTION
        A mention is what Notion inserts after typing @ in a text. Use it like any other rich text object, alone or
        together with texts. Notion notifies a person who is mentioned.

    .PARAMETER UserId
        The id of the person to mention, see Get-NotionUser.

    .PARAMETER PageId
        The id of the page to mention. Databases and users from the pipeline are mentioned as what they are.

    .PARAMETER DatabaseId
        The id of the database to mention.

    .PARAMETER Date
        The day or the moment to mention. A text is sent as it is, for example "2026-12-26" for a day.
        A [datetime] at midnight without a time zone is a day.

    .PARAMETER EndDate
        The end of a period that starts with -Date.

    .PARAMETER TimeZone
        The IANA time zone of -Date and -EndDate, for example Europe/Vienna. Both must then have a time and no offset;
        a [datetime] is sent with the time it shows.

    .PARAMETER Annotations
        The format of the mention, see New-NotionRichTextAnnotation.

    .EXAMPLE
        New-NotionRichTextMention -PageId "11111111-1111-4111-8111-111111111111"

        Mentions a page.

    .EXAMPLE
        $text = New-NotionRichTextText -Text "Due on "
        $date = New-NotionRichTextMention -Date "2026-12-31"
        New-NotionParagraphBlock -RichText $text, $date

        Creates a paragraph with a text and a date.

    .EXAMPLE
        New-NotionRichTextMention -Date "2026-12-31T10:00:00" -EndDate "2026-12-31T11:00:00" -TimeZone "Europe/Vienna"

        Mentions one hour in a time zone.

    .OUTPUTS
        rich_text_mention

    .LINK
        https://developers.notion.com/reference/rich-text#mention
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Creates an object, changes nothing in Notion')]
    [CmdletBinding(DefaultParameterSetName = "Page")]
    [OutputType([rich_text_mention])]
    param (
        [Parameter(Mandatory = $true, ParameterSetName = "User", HelpMessage = "The id of the person")]
        [ValidateNotNullOrEmpty()]
        [string] $UserId,

        [Parameter(Mandatory = $true, Position = 0, ParameterSetName = "Page", ValueFromPipelineByPropertyName = $true, HelpMessage = "The id of the page")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string] $PageId,

        [Parameter(Mandatory = $true, ParameterSetName = "Database", HelpMessage = "The id of the database")]
        [ValidateNotNullOrEmpty()]
        [string] $DatabaseId,

        [Parameter(Mandatory = $true, ParameterSetName = "Date", HelpMessage = "The day or the moment, a text or a datetime")]
        [ValidateNotNullOrEmpty()]
        [object] $Date,

        [Parameter(ParameterSetName = "Date", HelpMessage = "The end of the period, a text or a datetime")]
        [object] $EndDate,

        [Parameter(ParameterSetName = "Date", HelpMessage = "The IANA time zone, for example Europe/Vienna")]
        [string] $TimeZone,

        [Parameter(HelpMessage = "The format of the mention")]
        [object] $Annotations
    )

    process
    {
        $kind = $PSCmdlet.ParameterSetName
        # Pages, databases and users from the pipeline all have an id
        if ($MyInvocation.ExpectingInput -and $PSItem.object -in "database", "user")
        {
            $kind = $PSItem.object
        }
        $target = switch ($kind)
        {
            "User"
            {
                [rich_text_mention_user]::new($UserId ? $UserId : $PageId)
            }
            "Page"
            {
                [rich_text_mention_page]::new($PageId)
            }
            "Database"
            {
                [rich_text_mention_database]::new($DatabaseId ? $DatabaseId : $PageId)
            }
            "Date"
            {
                $period = @($Date, $EndDate)
                if ($TimeZone)
                {
                    # Notion refuses a time zone together with an offset
                    $period = @(foreach ($value in $period)
                        {
                            ($value -is [datetime]) ? $value.ToString("yyyy-MM-ddTHH:mm:ss", [cultureinfo]::InvariantCulture) : $value
                        })
                }
                [rich_text_mention_date]::new([rich_text_mention_date_structure]::new($period[0], $period[1], $TimeZone))
            }
        }
        return [rich_text]::Create("mention", $Annotations, $target, $null)
    }
}
