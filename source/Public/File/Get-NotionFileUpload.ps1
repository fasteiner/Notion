function Get-NotionFileUpload
{
    <#
    .SYNOPSIS
        Gets the file uploads of the integration.

    .DESCRIPTION
        Returns one file upload by its id, or lists the uploads of the integration. An upload that
        is not attached to a page or a block within an hour is deleted by Notion.

    .PARAMETER FileUploadId
        The id of one file upload. Accepts ids and uploads from the pipeline.

    .PARAMETER Status
        Lists only the uploads with this status: pending, uploaded, expired or failed.

    .PARAMETER First
        Lists only the first uploads, at most this number.

    .EXAMPLE
        Get-NotionFileUpload -Status uploaded

        Lists the uploads whose content has arrived.

    .EXAMPLE
        Get-NotionFileUpload -FileUploadId "a02fc1d3-db8b-45c5-a222-27595b15aea7"

        Returns one upload.

    .OUTPUTS
        notion_file_upload

    .LINK
        https://developers.notion.com/reference/list-file-uploads
    #>
    [CmdletBinding(DefaultParameterSetName = "List")]
    [OutputType([notion_file_upload])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ParameterSetName = "Id", ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The id of the file upload")]
        [Alias("Id")]
        [ValidateNotNullOrEmpty()]
        [string] $FileUploadId,

        [Parameter(ParameterSetName = "List", HelpMessage = "The status of the uploads to list")]
        [ValidateSet("pending", "uploaded", "expired", "failed")]
        [string] $Status,

        [Parameter(ParameterSetName = "List", HelpMessage = "The number of uploads to list at most")]
        [ValidateRange(1, [int]::MaxValue)]
        [int] $First
    )

    process
    {
        $call = @{ uri = "/file_uploads"; method = "GET" }
        if ($FileUploadId)
        {
            $call.uri += "/$FileUploadId"
        }
        elseif ($Status)
        {
            $call.uri += "?status=$($Status.ToLowerInvariant())"
        }
        if ($First)
        {
            $call.first = $First
        }
        foreach ($upload in Invoke-NotionApiCall @call)
        {
            [notion_file_upload]::ConvertFromObject($upload)
        }
    }
}
