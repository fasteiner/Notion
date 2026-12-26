# File: File upload

[API Reference](https://developers.notion.com/reference/file-upload)

```mermaid
classDiagram
    class notion_file_upload {
        [string] $object = "file_upload"
        [string] $id
        [string] $status
        [string] $filename
        [string] $content_type
        [System.Nullable[long]] $content_length
        [string] $created_time
        [string] $expiry_time
        ConvertFromObject()
    }
    class notion_uploaded_file_structure {
        [string] $id
    }
    class notion_uploaded_file {
        [notion_uploaded_file_structure] $file_upload
        ConvertFromObject()
        ToString()
    }
    `notion_uploaded_file_structure` <.. `notion_uploaded_file`:uses
    `notion_file` --|> `notion_uploaded_file`:inherits
```

`notion_file_upload` is the upload itself, with its status: pending, uploaded, expired or failed. An upload that is not attached to anything is deleted at `expiry_time`.

`notion_uploaded_file` is the file object that attaches an upload to a block, a property, an icon or a cover. It has only the ID of the upload.

## Related Classes

- [notion_file](./01_file.md)
