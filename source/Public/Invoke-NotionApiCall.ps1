function Invoke-NotionApiCall
{
    <#
    .SYNOPSIS
        Sends a request to the Notion API and returns the result.

    .DESCRIPTION
        All commands of this module call Notion through this command.

        Lists come back complete: Notion returns at most 100 items per answer, and the command follows its cursor
        until there are no more, or until -First is reached. An empty list returns nothing. PUT, PATCH and DELETE requests
        are sent once and return the items of that answer.

        If Notion ends a list early (request_status "incomplete"), the command writes a warning.

        When Notion slows the requests down (HTTP 429 and 529), the command waits as long as Notion asks and tries
        again, up to five times. GET requests are also repeated after a server error (HTTP 500, 502, 503 and 504).

        Dates come back as the text that Notion sent, with their time zone.

        A refused request or a lost connection writes an error with Notion's own explanation and returns nothing,
        not even the items that had arrived before. Use -ErrorAction Stop to handle it with try and catch. The error
        id is Notion's code, for example "Notion.object_not_found,Invoke-NotionApiCall".

    .PARAMETER Uri
        The endpoint, for example "/users/me", or its full address.
        The key goes to the connected API only: another address is refused unless -APIKey is given as well.
        It has to be https, except for a server on this computer.

    .PARAMETER APIKey
        The API key for this call. Default: the key of Connect-Notion.

    .PARAMETER APIVersion
        The version of the Notion API for this call. Default: the version of Connect-Notion.

    .PARAMETER Method
        The HTTP method: GET, POST, PUT, DELETE or PATCH. Default: GET.

    .PARAMETER Body
        The body of the request as a hashtable or an object. It is sent as JSON and never changed.

    .PARAMETER QueryParameter
        Parameters for the address, also for POST requests. An array repeats its parameter.

    .PARAMETER Form
        The fields of a multipart/form-data request, for example a file. It replaces the body.
        PowerShell opens a file for reading and writing, so a write-protected file has to be copied first.

    .PARAMETER FileName
        A log file that gets one line for each request: the method, the address and the status.

    .PARAMETER PageSize
        The number of items to ask for in each answer (1 to 100). It does not limit the result, -First does.

    .PARAMETER First
        The number of items to return at most. Default: all.

    .PARAMETER ItemField
        The name of the field with the items, for a list that Notion does not mark as one ("object": "list"), such as
        "templates". Without it, such an answer comes back as it is, with the first items only.

    .PARAMETER Raw
        Returns the whole answer instead of the items of a list. "results" (or the field of -ItemField) holds the items of all answers.

    .EXAMPLE
        Invoke-NotionApiCall -Uri "/users"

        Returns all users of the workspace.

    .EXAMPLE
        Invoke-NotionApiCall -Uri "/search" -Method POST -Body @{ query = "Roadmap" } -First 10

        Returns the first ten pages and databases with "Roadmap" in their title.

    .EXAMPLE
        Invoke-NotionApiCall -Uri "/databases/$databaseId/query" -Method POST -QueryParameter @{ filter_properties = "title", "a%3Bc" }

        Returns the entries of a database with two of their properties.

    .EXAMPLE
        try
        {
            Invoke-NotionApiCall -Uri "/pages/$pageId" -ErrorAction Stop
        }
        catch
        {
            if ($_.CategoryInfo.Category -eq "ObjectNotFound") { "The page is not shared with this integration." }
        }

        Handles a missing page.

    .INPUTS
        None

    .OUTPUTS
        The objects of the answer, or the items of a list.

    .LINK
        https://developers.notion.com/reference/intro
    #>

    [CmdletBinding(DefaultParameterSetName = "Body")]
    [OutputType([pscustomobject], [object[]])]
    param (
        [Parameter(Mandatory = $true, Position = 0, HelpMessage = "The endpoint, for example /users/me")]
        [ValidateNotNullOrEmpty()]
        [string]$Uri,
        [Parameter(HelpMessage = "The API key for this call")]
        [securestring]$APIKey = $script:NotionAPIKey,
        [Parameter(HelpMessage = "The version of the Notion API for this call")]
        [string]$APIVersion = $script:NotionAPIVersion,
        [Parameter(HelpMessage = "The HTTP method")]
        [ValidateSet("GET", "POST", "PUT", "DELETE", "PATCH")]
        [string]$Method = "GET",
        [Parameter(ParameterSetName = "Body", HelpMessage = "The body of the request as a hashtable or an object")]
        [object]$Body,
        [Parameter(HelpMessage = "Parameters for the address. An array repeats its parameter")]
        [System.Collections.IDictionary]$QueryParameter = @{},
        [Parameter(Mandatory = $true, ParameterSetName = "Form", HelpMessage = "The fields of a multipart/form-data request")]
        [System.Collections.IDictionary]$Form,
        [Parameter(HelpMessage = "A log file for the requests")]
        [string]$FileName,
        [Parameter(HelpMessage = "The number of items to ask for in each answer. Maximum: 100")]
        [ValidateRange(1, 100)]
        [int]$PageSize,
        [Parameter(HelpMessage = "The number of items to return at most")]
        [ValidateRange(1, [int]::MaxValue)]
        [int]$First,
        [Parameter(HelpMessage = "The field with the items of a list, if it is not results")]
        [ValidateNotNullOrEmpty()]
        [string]$ItemField,
        [Parameter(HelpMessage = "Return the whole answer instead of the items of a list")]
        [switch]$Raw
    )

    process
    {
        $maxPageSize = 100

        if (-not $APIKey)
        {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    [System.InvalidOperationException]::new("API key is not set. Please use Connect-Notion to set the API key."),
                    "APIKeyNotSet",
                    [System.Management.Automation.ErrorCategory]::AuthenticationError,
                    $Uri
                ))
            return
        }

        $plainKey = ($APIKey | ConvertFrom-SecureString -AsPlainText).Trim()
        if ($plainKey -notmatch "^[A-Za-z0-9._~+/=-]+$")
        {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("The API key is empty or has characters that no key of Notion has, for example a line break."),
                    "APIKeyNotValid",
                    [System.Management.Automation.ErrorCategory]::AuthenticationError,
                    $Uri
                ))
            return
        }

        $address = Resolve-NotionUri -Uri $Uri -AnyHost:$PSBoundParameters.ContainsKey("APIKey")
        if (-not $address)
        {
            $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                    [System.ArgumentException]::new("The key is not sent to $Uri. It has to be an https address of the connected API."),
                    "UriNotAllowed",
                    [System.Management.Automation.ErrorCategory]::InvalidArgument,
                    $Uri
                ))
            return
        }

        $headers = @{
            "Authorization"  = "Bearer $plainKey"
            "Accept"         = "application/json"
            "Notion-Version" = $APIVersion ? $APIVersion : "2022-06-28"
        }

        # The caller's body stays as it is: the paging parameters go into a copy.
        $payload = Copy-NotionRequestBody -Body $Body
        $items = [System.Collections.Generic.List[object]]::new()
        $cursor = $null
        $incomplete = $null
        # The field with the items. Without -ItemField, the first answer decides.
        $field = $ItemField
        while ($true)
        {
            # https://developers.notion.com/reference/intro#pagination
            # GET requests take the paging parameters in the query string, POST requests in the body.
            $paging = [ordered]@{}
            if ($First)
            {
                $paging["page_size"] = [Math]::Min($PageSize ? $PageSize : $maxPageSize, $First - $items.Count)
            }
            elseif ($PageSize)
            {
                $paging["page_size"] = $PageSize
            }
            if ($cursor)
            {
                $paging["start_cursor"] = $cursor
            }

            $query = [ordered]@{}
            foreach ($name in $QueryParameter.Keys)
            {
                $query[$name] = $QueryParameter[$name]
            }
            $target = $Method -eq "POST" ? $payload : $query
            foreach ($name in $paging.Keys)
            {
                $target[$name] = $paging[$name]
            }

            $request = @{ Uri = Join-NotionQueryString -Uri $address -Parameter $query; Method = $Method; Headers = $headers }
            if ($PSCmdlet.ParameterSetName -eq "Form")
            {
                $request.Form = $Form
            }
            elseif ($Method -eq "POST" -or $null -ne $Body)
            {
                $request.Body = Invoke-NotionQuietly -ArgumentList $payload -ScriptBlock {
                    param ($payload)
                    ConvertTo-Json -InputObject $payload -EnumsAsStrings -Depth 100 -Compress
                }
                if ($request.Body -isnot [string])
                {
                    $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                            [System.ArgumentException]::new("The body cannot be sent as JSON: $($request.Body)"),
                            "BodyNotValid",
                            [System.Management.Automation.ErrorCategory]::InvalidArgument,
                            $request.Uri
                        ))
                    return
                }
            }

            $response = Send-NotionRequest @request -FileName $FileName
            if ($response.Exception -or $response.StatusCode -ge 400 -or $response.Content -isnot [pscustomobject])
            {
                $PSCmdlet.WriteError((New-NotionErrorRecord -Method $Method -Uri $request.Uri -Response $response))
                return
            }

            $content = $response.Content
            $names = @($content.PSObject.Properties.Name)
            if (-not $field)
            {
                if ($content.object -eq "list" -and "results" -in $names)
                {
                    $field = "results"
                }
                else
                {
                    return $content
                }
            }
            if ($content.request_status.type -eq "incomplete")
            {
                $incomplete = $content.request_status.incomplete_reason
            }
            foreach ($item in $content.$field)
            {
                $items.Add($item)
            }
            # Only reading goes on: a request that changes something must not be sent again.
            $isList = $field -in $names
            if ($isList -and ($Method -notin "GET", "POST" -or -not $content.has_more -or ($First -and $items.Count -ge $First)))
            {
                break
            }
            if (-not $isList -or -not $content.next_cursor -or $content.next_cursor -eq $cursor)
            {
                $PSCmdlet.WriteError([System.Management.Automation.ErrorRecord]::new(
                        [System.InvalidOperationException]::new($isList ? "Notion announced more items but no way to get them. The list would be incomplete." : "The answer of Notion has no list '$field'."),
                        "Notion.IncompleteList",
                        [System.Management.Automation.ErrorCategory]::InvalidResult,
                        $address
                    ))
                return
            }
            $cursor = $content.next_cursor
        }

        if ($incomplete -and -not ($First -and $items.Count -ge $First))
        {
            Write-Warning "Notion did not return the whole list ($incomplete). Narrow the request down, for example with a filter."
        }
        if ($First -and $items.Count -gt $First)
        {
            $items.RemoveRange($First, $items.Count - $First)
        }
        if ($Raw)
        {
            $content.$field = $items.ToArray()
            return $content
        }
        return $items.ToArray()
    }
}
