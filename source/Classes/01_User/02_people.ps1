class notion_people_user : notion_user
{
    # https://developers.notion.com/reference/user#people
    # A people property can also hold a connection (type "bot") or a group (object "group").
    [object]$person
    [string]$person_email

    notion_people_user()
    {
    }

    static [notion_people_user] ConvertFromObject($Value)
    {
        if ($null -eq $Value)
        {
            return $null
        }
        if ($Value -is [notion_people_user])
        {
            return $Value
        }
        $people = [notion_people_user]::new()
        foreach ($name in "object", "id", "type", "name", "avatar_url")
        {
            if ($null -ne $Value.$name)
            {
                $people.$name = $Value.$name
            }
        }
        if ($null -ne $Value.person)
        {
            $people.person = $Value.person
            # only sent when the connection may read email addresses
            if ($null -ne $Value.person.email)
            {
                $people.person_email = $Value.person.email
            }
        }
        return $people
    }
}
