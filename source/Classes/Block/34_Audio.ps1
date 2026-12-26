class notion_audio_block : notion_block
# https://developers.notion.com/reference/block#audio
{
    [notion_blocktype] $type = "audio"
    [notion_file] $audio

    notion_audio_block()
    {
    }

    # [notion_audio_block]::new("https://example.com/sample.mp3")
    # [notion_audio_block]::new($notionFile)
    notion_audio_block($file)
    {
        $this.audio = ($file -is [string]) ? [notion_external_file]::new($file) : [notion_file]::ConvertFromObject($file)
    }

    notion_audio_block([string] $url, $caption)
    {
        $this.audio = [notion_external_file]::new("", $caption, $url)
    }

    static [notion_audio_block] ConvertFromObject($Value)
    {
        if ($Value -is [notion_audio_block])
        {
            return $Value
        }
        return [notion_audio_block]::new($Value.audio)
    }
}
