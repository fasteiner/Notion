class notion_verification_database_property : notion_empty_database_property
# https://developers.notion.com/reference/property-object#verification
# Read only: Notion creates the property for a wiki, it cannot be created with the API.
{
    [hashtable] $verification

    notion_verification_database_property() : base("verification")
    {
        $this.verification = @{}
    }

    static [notion_verification_database_property] ConvertFromObject($Value)
    {
        return [notion_verification_database_property]::new()
    }
}
