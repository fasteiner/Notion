class notion_email_page_property : PagePropertiesBase
# https://developers.notion.com/reference/page-property-values#email
{
    # $null when the property is empty. No type: a [string] would turn $null into "", which the API refuses.
    $email

    notion_email_page_property($email) : base("email")
    {
        if ($email.Length -gt 200)
        {
            throw [System.ArgumentException]::new("The email must be 200 characters or less.")
        }
        $this.email = $email ? [string]$email : $null
    }

    [hashtable] ToRequest()
    {
        return @{ email = $this.email ? $this.email : $null }
    }

    static [notion_email_page_property] ConvertFromObject($Value)
    {
        return [notion_email_page_property]::new($Value.email)
    }
}
