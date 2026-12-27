class notion_bot_user : notion_user
# https://developers.notion.com/reference/user#bots
{
    # owner, workspace_name and more as the API returns them; empty for the bots of others
    [object] $bot

    notion_bot_user()
    {
        $this.type = "bot"
    }

    static [notion_bot_user] ConvertFromObject($Value)
    {
        if ($null -eq $Value -or $Value -is [notion_bot_user])
        {
            return $Value
        }
        $user = [notion_bot_user]::new()
        $user.SetUser($Value)
        $user.bot = $Value.bot
        return $user
    }
}
