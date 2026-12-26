# Block: Audio

[API Reference](https://developers.notion.com/reference/block#audio)

```mermaid
classDiagram
    class notion_audio_block {
        [notion_blocktype] $type = "audio"
        [notion_file] $audio
        ConvertFromObject()
    }
    `notion_file` <.. `notion_audio_block`:uses
    `notion_block` --|> `notion_audio_block`:inherits
```

An audio file with a player, made with `New-NotionAudioBlock`. The file is an external one with a URL, or one that was uploaded.

## Related Classes

- [notion_block](./04_Block.md)
- [notion_file](../File/01_file.md)
