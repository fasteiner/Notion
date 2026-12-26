class notion_people_page_property : PagePropertiesBase
# https://developers.notion.com/reference/page-property-values#people
{
    # People, bots and groups; the API may tell only the id
    [notion_user[]] $people = @()

    notion_people_page_property([object[]]$people) : base("people")
    {
        $this.people = @(foreach ($person in $people)
            {
                $user = [notion_user]::ConvertFromObject($person)
                [PagePropertiesBase]::AssertId($user, $person, "people")
                $user
            })
    }

    [bool] CanWrite()
    {
        return -not $this.IsCutOff() -and $this.FitsRequest($this.people)
    }

    hidden [int] CountLimited()
    {
        return $this.people.Count
    }

    [hashtable] ToRequest()
    {
        return @{ people = @(foreach ($person in $this.people) { @{ id = $person.id } }) }
    }

    static [notion_people_page_property] ConvertFromObject($Value)
    {
        return [notion_people_page_property]::new($Value.people)
    }
}
