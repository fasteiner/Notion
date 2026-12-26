function Send-NotionFile
{
    <#
    .SYNOPSIS
        Uploads a local file to Notion.

    .DESCRIPTION
        Uploads a file and returns a file object, ready for a file, image, PDF, video or audio
        block, a file property, an icon or a cover. Files larger than 20 MB are sent in parts,
        which needs a paid workspace. Notion deletes the upload after one hour if it is not
        attached to anything by then.

        Only the name of the file is sent to Notion, never its folder.

    .PARAMETER Path
        The file to upload. The path is taken literally, wildcard characters are not expanded.
        Accepts paths and files from the pipeline.

    .PARAMETER Name
        The name of the file in Notion, with its extension. The default is the name of the local file.
        File blocks and file properties show it.

    .PARAMETER ContentType
        The MIME type, for example "application/pdf". Without it Notion uses the extension of the name.

    .EXAMPLE
        $file = Send-NotionFile -Path ./report.pdf
        Get-NotionFileUpload -FileUploadId $file.file_upload.id

        Uploads a file and shows what Notion knows about it.

    .EXAMPLE
        Get-ChildItem ./photos -Filter *.png | Send-NotionFile

        Uploads several files.

    .OUTPUTS
        notion_uploaded_file

    .LINK
        https://developers.notion.com/reference/create-file
    #>
    [CmdletBinding(SupportsShouldProcess = $true)]
    [OutputType([notion_uploaded_file])]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true, HelpMessage = "The file to upload")]
        [Alias("LiteralPath", "PSPath", "FullName")]
        [ValidateNotNullOrEmpty()]
        [string] $Path,

        [Parameter(HelpMessage = "The name of the file in Notion")]
        [ValidateNotNullOrEmpty()]
        [string] $Name,

        [Parameter(HelpMessage = "The MIME type of the file")]
        [ValidateNotNullOrEmpty()]
        [string] $ContentType
    )

    process
    {
        $file = if (Test-Path -LiteralPath $Path -PathType Leaf) { Get-Item -LiteralPath $Path -Force }
        if ($file -isnot [System.IO.FileInfo])
        {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("'$Path' is not a file, nothing was uploaded."),
                    "NoFileToUpload",
                    [System.Management.Automation.ErrorCategory]::InvalidArgument,
                    $Path
                ))
            return
        }
        if (-not $PSCmdlet.ShouldProcess($file.Name, "Upload file"))
        {
            return
        }
        try
        {
            # The length of the opened file: that of a symbolic link is another one
            $stream = [System.IO.File]::Open($file.FullName, "Open", "Read", "ReadWrite")
        }
        catch
        {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    $_.Exception.GetBaseException(), "FileNotReadable", [System.Management.Automation.ErrorCategory]::OpenError, $Path))
            return
        }
        try
        {
            if ($stream.Length -eq 0)
            {
                $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                        [System.ArgumentException]::new("'$Path' is empty, nothing was uploaded."),
                        "NoFileToUpload",
                        [System.Management.Automation.ErrorCategory]::InvalidArgument,
                        $Path
                    ))
                return
            }

            # Notion takes up to 20 MB at once; larger files in parts of 5 to 20 MB
            $partSize = if ($stream.Length -gt 20MB) { 10MB } else { 20MB }
            $parts = [int] [System.Math]::Ceiling($stream.Length / $partSize)
            $body = @{ mode = "single_part"; filename = if ($Name) { $Name } else { $file.Name } }
            if ($ContentType)
            {
                $body.content_type = $ContentType
            }
            if ($parts -gt 1)
            {
                $body.mode = "multi_part"
                $body.number_of_parts = $parts
            }
            $upload = Invoke-NotionApiCall -uri "/file_uploads" -method POST -body $body
            if ($null -eq $upload)
            {
                return
            }

            # The address is made from the id. upload_url of the answer is not used: the token must
            # not go anywhere but to the address of the connection.
            $address = "/file_uploads/$($upload.id)"
            $answer = Send-NotionFilePart -Source $stream -Name $file.Name -Uri "$address/send" -PartSize $partSize -Count $parts
            if ($null -ne $answer -and $parts -gt 1)
            {
                $answer = Invoke-NotionApiCall -uri "$address/complete" -method POST -body @{}
            }
            if ($answer.status -ne "uploaded")
            {
                $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                        [System.InvalidOperationException]::new("The upload of '$($file.Name)' was not completed. It cannot be used."),
                        "UploadNotCompleted",
                        [System.Management.Automation.ErrorCategory]::OperationStopped,
                        $upload.id
                    ))
                return
            }
            $result = [notion_uploaded_file]::new($upload.id)
            # Notion removes characters such as umlauts from the name of the upload, the name of the block keeps them
            $result.name = $body.filename
            return $result
        }
        finally
        {
            $stream.Dispose()
        }
    }
}
