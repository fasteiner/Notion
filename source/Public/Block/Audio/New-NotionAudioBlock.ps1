function New-NotionAudioBlock
{
    <#
    .SYNOPSIS
        Creates a new Notion audio block.

    .DESCRIPTION
        The New-NotionAudioBlock function creates an audio block from the URL of an audio file, with an optional
        caption, or from an existing Notion file object.

    .PARAMETER Url
        The public URL of the audio file, for example an .mp3 or .wav file.

    .PARAMETER Caption
        The caption of the audio block, a string or rich text objects.

    .PARAMETER File
        An existing Notion file object, for example the result of New-NotionFile.

    .EXAMPLE
        New-NotionAudioBlock -Url "https://example.com/sample.mp3" -Caption "Interview"

        Creates an audio block for the external file with a caption.

    .OUTPUTS
        [notion_audio_block]

    .LINK
        https://developers.notion.com/reference/block#audio
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Creates an object, changes nothing in Notion')]
    [CmdletBinding(DefaultParameterSetName = "Url")]
    [OutputType([notion_audio_block])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ParameterSetName = "Url", HelpMessage = "The public URL of the audio file")]
        [ValidateNotNullOrEmpty()]
        [string] $Url,

        [Parameter(ParameterSetName = "Url", HelpMessage = "The caption, a string or rich text objects")]
        [object] $Caption,

        [Parameter(Mandatory = $true, ValueFromPipeline = $true, ParameterSetName = "File", HelpMessage = "An existing Notion file object")]
        [notion_file] $File
    )

    process
    {
        if ($PSCmdlet.ParameterSetName -eq "File")
        {
            return [notion_audio_block]::new($File)
        }
        return [notion_audio_block]::new($Url, $Caption)
    }
}
