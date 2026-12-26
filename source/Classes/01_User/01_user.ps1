class notion_user : System.IComparable, System.IEquatable[object]
{
    # https://developers.notion.com/reference/user
    [string]$object = "user"
    [string]$id
    [string]$type
    [string]$name
    [string]$avatar_url

    notion_user()
    {
    }

    notion_user([object]$user)
    {
        $this.id = $user.id
        $this.type = $user.type
        $this.name = $user.name
        $this.avatar_url = $user.avatar_url
    }

    notion_user([string]$id)
    {
        $this.id = $id
    }

    [int] CompareTo([object]$other)
    {
        if ($null -eq $other)
        {
            return 1
        }
        if ($other -isnot [notion_user])
        {
            throw [System.ArgumentException]::new("The argument must be a user object.")
        }
        # Compare this instance with other based on id, name, type and avatar_url
        if ($this.id -eq $other.id -and $this.name -eq $other.name -and $this.type -eq $other.type -and $this.avatar_url -eq $other.avatar_url)
        {
            return 0
        }
        else
        {
            return -1
        }
    }
    [bool] Equals([object]$other)
    {
        # Check if the other object is a user and if it is equal to this instance
        if ($other -is [notion_user])
        {
            return $this.CompareTo($other) -eq 0
        }
        return $false
    }

    # What every kind of user has; what the API does not tell (a partial user has only an id) stays $null.
    hidden [void] SetUser($Value)
    {
        $this.object = $Value.object ?? "user"
        $this.id = $Value.id
        $this.type = $Value.type ?? [NullString]::Value
        $this.name = $Value.name ?? [NullString]::Value
        $this.avatar_url = $Value.avatar_url ?? [NullString]::Value
    }

    # A person becomes a notion_people_user, a bot a notion_bot_user; a partial user and a group stay a notion_user.
    static [notion_user] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_user])
        {
            return $Value
        }
        if ($Value -is [string])
        {
            return [notion_user]::new($Value)
        }
        $user = switch ($Value.type)
        {
            "person" { [notion_people_user]::ConvertFromObject($Value) }
            "bot" { [notion_bot_user]::ConvertFromObject($Value) }
            default { [notion_user]::new() }
        }
        $user.SetUser($Value)
        return $user
    }
}
