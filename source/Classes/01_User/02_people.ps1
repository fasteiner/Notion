class notion_person
# https://developers.notion.com/reference/user#people
{
    # $null when the integration may not read mail addresses
    [string] $email

    notion_person([string]$email)
    {
        $this.email = $email ? $email : [NullString]::Value
    }

    static [notion_person] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_person])
        {
            return $Value
        }
        return [notion_person]::new($Value.email)
    }
}

class notion_people_user : notion_user
# https://developers.notion.com/reference/user#people
{
    [notion_person] $person

    notion_people_user()
    {
        $this.type = "person"
    }

    static [notion_people_user] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_people_user])
        {
            return $Value
        }
        $user = [notion_people_user]::new()
        $user.SetUser($Value)
        $user.person = [notion_person]::ConvertFromObject($Value.person)
        return $user
    }
}
