class notion_verification
# https://developers.notion.com/reference/page-property-values#verification
{
    [notion_page_verification_state] $state
    # $null: the page is not verified
    [notion_user] $verified_by
    # The period of the verification; $null: it does not expire, or the page is not verified
    [notion_date_page_property_structure] $date

    #Constructors
    notion_verification()
    {
    }

    notion_verification($state, $verified_by, $date)
    {
        $this.state = [Enum]::Parse([notion_page_verification_state], $state)
        if ($null -ne $verified_by)
        {
            $this.verified_by = [notion_user]::new($verified_by)
        }
        $this.date = [notion_date_page_property_structure]::ConvertFromObject($date)
    }

    #Methods
    static [notion_verification] ConvertFromObject($Value)
    {
        if ($null -eq $Value)
        {
            return $null
        }
        return [notion_verification]::new($Value.state, $Value.verified_by, $Value.date)
    }
}

class notion_verification_page_property : PagePropertiesBase{
    [notion_verification] $verification

    notion_verification_page_property() : base("verification")
    {
        $this.verification = [notion_verification]::new()
    }

    notion_verification_page_property($state, $verified_by, $date) : base("verification")
    {
        $this.verification = [notion_verification]::new($state, $verified_by, $date)
    }

    static [notion_verification_page_property] ConvertFromObject($Value)
    {
        $verification_obj = [notion_verification_page_property]::new()
        $verification_obj.verification = [notion_verification]::ConvertFromObject($Value.verification)
        return $verification_obj
    }
}
