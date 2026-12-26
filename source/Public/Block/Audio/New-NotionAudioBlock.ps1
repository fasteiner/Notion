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
        A file object (see New-NotionFile), a hashtable of the same form, or an object with the file in its property "audio".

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
        [ValidatePattern('^https?://', ErrorMessage = "'{0}' is neither a file nor a URL. A URL starts with http:// or https://, a file goes to -File.")]
        [string] $Url,

        [Parameter(ParameterSetName = "Url", HelpMessage = "The caption, a string or rich text objects")]
        [object] $Caption,

        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ParameterSetName = "File", HelpMessage = "An existing Notion file object")]
        [ValidateNotNull()]
        [object] $File
    )

    process
    {
        $block = $PSCmdlet.ParameterSetName -eq "File" ?
        [notion_audio_block]::new((ConvertTo-NotionBlockFile -Value $File -Type audio)) :
        [notion_audio_block]::new($Url, $Caption)
        $block.SetNotGivenParameters($PSBoundParameters)
        return $block
    }
}
