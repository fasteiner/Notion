class rich_text_mention_template_mention_structure_base
# https://developers.notion.com/reference/rich-text#template-mention-type-object
{
    [string] $type

    rich_text_mention_template_mention_structure_base([string] $type)
    {
        $this.type = $type
    }
}

class rich_text_mention_template_mention_template_mention_date_structure : rich_text_mention_template_mention_structure_base
{
    [string] $template_mention_date = "today"

    rich_text_mention_template_mention_template_mention_date_structure() : base("template_mention_date")
    {
    }

    rich_text_mention_template_mention_template_mention_date_structure([string] $template_mention_date) : base("template_mention_date")
    {
        if ($template_mention_date -notin @("today", "now"))
        {
            throw [System.ArgumentException]::new("Invalid template mention '$template_mention_date'. Allowed values: today, now.")
        }
        $this.template_mention_date = $template_mention_date.ToLowerInvariant()
    }
}

class rich_text_mention_template_mention_template_mention_user_structure : rich_text_mention_template_mention_structure_base
{
    [string] $template_mention_user = "me"

    rich_text_mention_template_mention_template_mention_user_structure() : base("template_mention_user")
    {
    }

    rich_text_mention_template_mention_template_mention_user_structure([string] $template_mention_user) : base("template_mention_user")
    {
        if ($template_mention_user -notin @("me"))
        {
            throw [System.ArgumentException]::new("Invalid template mention '$template_mention_user'. Allowed values: me.")
        }
        $this.template_mention_user = $template_mention_user.ToLowerInvariant()
    }
}

class rich_text_mention_template_mention : rich_text_mention_base
# https://developers.notion.com/reference/rich-text#mention
{
    [rich_text_mention_template_mention_structure_base] $template_mention

    rich_text_mention_template_mention() : base("template_mention")
    {
    }

    rich_text_mention_template_mention([rich_text_mention_template_mention_structure_base] $template_mention) : base("template_mention")
    {
        $this.template_mention = $template_mention
    }

    # "me" for the user, "today" or "now" for a date
    rich_text_mention_template_mention([string] $value) : base("template_mention")
    {
        if ($value -eq "me")
        {
            $this.template_mention = [rich_text_mention_template_mention_template_mention_user_structure]::new($value)
        }
        else
        {
            $this.template_mention = [rich_text_mention_template_mention_template_mention_date_structure]::new($value)
        }
    }

    # Expects the content of the mention: { "type": "template_mention_date", "template_mention_date": "today" }
    static [rich_text_mention_template_mention] ConvertFromObject($Value)
    {
        return [rich_text_mention_template_mention]::new([string]$Value."$($Value.type)")
    }

    hidden [PSCustomObject] GetRequestContent()
    {
        $name = $this.template_mention.type
        return [PSCustomObject]@{
            type  = $name
            $name = $this.template_mention.$name
        }
    }
}
