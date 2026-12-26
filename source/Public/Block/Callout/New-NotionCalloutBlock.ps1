function New-NotionCalloutBlock
{
    <#
    .SYNOPSIS
        Creates a new Notion callout block object.

    .DESCRIPTION
        This function creates a new instance of the notion_callout_block class.
        Every parameter is optional. Without any parameter an empty callout is created.

    .PARAMETER RichText
        The rich text content for the callout block.

    .PARAMETER Icon
        The icon for the callout block: an emoji, the URL of an image, or an icon object.

    .PARAMETER Color
        The color for the callout block.
        
    .EXAMPLE
    New-NotionCalloutBlock -RichText "Hello" -Icon ":bulb:" -Color "yellow"
    
    .EXAMPLE
    New-NotionCalloutBlock -RichText "Hello"

    .EXAMPLE
    New-NotionCalloutBlock
    
    .OUTPUTS
        notion_callout_block
    #>
    [CmdletBinding(DefaultParameterSetName = 'Default')]
    [OutputType([notion_callout_block])]
    param (
        [Parameter(ParameterSetName = 'Default', HelpMessage = 'Rich text content array for the callout block.')]
        [Object[]] $RichText,

        [Parameter(ParameterSetName = 'Default', HelpMessage = 'Icon (object). Can be an emoji or a file.')]
        $Icon,

        [Parameter(ParameterSetName = 'Default', HelpMessage = 'Color of the callout block.')]
        [notion_color] $Color = [notion_color]::Default
    )
    if ($PSBoundParameters.Count -eq 0)
    {
        return [notion_callout_block]::new()
    }
    return [notion_callout_block]::new($RichText, $Icon, $Color)
}
