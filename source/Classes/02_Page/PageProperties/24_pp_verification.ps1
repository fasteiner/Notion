class notion_verification
# https://developers.notion.com/reference/page-property-values#verification
{
    [notion_page_verification_state] $state
    # Notion sets who verified the page, it cannot be written
    [notion_user] $verified_by
    # From when until when the page is verified; $null: without an end
    [notion_date_page_property_structure] $date

    notion_verification()
    {
    }

    notion_verification($state, $verified_by, $date)
    {
        $this.state = $state
        $this.verified_by = [notion_user]::ConvertFromObject($verified_by)
        $this.date = [notion_date_page_property_structure]::ConvertFromObject($date)
    }

    static [notion_verification] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_verification])
        {
            return $Value
        }
        return [notion_verification]::new($Value.state, $Value.verified_by, $Value.date)
    }
}

class notion_verification_page_property : PagePropertiesBase
{
    # $null when the page was never verified
    [notion_verification] $verification

    notion_verification_page_property() : base("verification")
    {
        $this.verification = [notion_verification]::new()
    }

    notion_verification_page_property($state, $verified_by, $date) : base("verification")
    {
        $this.verification = [notion_verification]::new($state, $verified_by, $date)
    }

    # A page that was never verified has nothing to send.
    [bool] IsReadOnly()
    {
        return $null -eq $this.verification
    }

    # Sending a verification again would make this integration the one who verified the page.
    [bool] CanWrite()
    {
        return $this.verification.state -eq "unverified" -or ($this.verification.state -eq "verified" -and -not $this.verification.verified_by)
    }

    [hashtable] ToRequest()
    {
        $request = @{ state = $this.verification.state }
        if ($this.verification.date -and $this.verification.state -eq "verified")
        {
            $request.date = $this.verification.date.ToRequest()
        }
        return @{ verification = $request }
    }

    static [notion_verification_page_property] ConvertFromObject($Value)
    {
        $verification_obj = [notion_verification_page_property]::new()
        $verification_obj.verification = [notion_verification]::ConvertFromObject($Value.verification)
        return $verification_obj
    }
}
