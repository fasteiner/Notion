<#
    Runs the examples of the help and of the documentation, without Notion and without a token
    (tests/QA/examples.tests.ps1). Everything runs in a process of its own: the module registers its
    classes for the whole process, and the other tests keep theirs. It cannot ask for input, so a
    missing value is an error and never a test that waits.
#>

$script:powershell = $null
$script:folder = $null

function Get-NotionExample
{
    <#
        One object for each example: Name ('Get-NotionPage #1', 'README.md #2') and Code.
        In the help, the code of an example ends at its first empty line, the rest describes it.
    #>
    param ([Parameter(Mandatory = $true)][string]$ProjectPath)

    foreach ($file in Get-ChildItem -Path "$ProjectPath/source/Public" -Recurse -Filter '*.ps1' | Sort-Object -Property Name)
    {
        $ast = [System.Management.Automation.Language.Parser]::ParseFile($file.FullName, [ref]$null, [ref]$null)
        $functions = $ast.FindAll({ $args[0] -is [System.Management.Automation.Language.FunctionDefinitionAst] }, $false)
        foreach ($function in $functions)
        {
            $number = 0
            foreach ($example in $function.GetHelpContent().Examples)
            {
                $number++
                $code = ($example.Trim() -split '\r?\n[ \t]*\r?\n')[0] -replace '(?m)^[ \t]*PS[^>\r\n]*>[ \t]?'
                [pscustomobject]@{ Name = "$($function.Name) #$number"; Code = $code }
            }
        }
    }

    $pages = @(Get-Item -Path "$ProjectPath/README.md") +
        @(Get-ChildItem -Path "$ProjectPath/source/WikiSource", "$ProjectPath/docs" -Recurse -Filter '*.md' | Sort-Object -Property Name)
    foreach ($page in $pages)
    {
        $number = 0
        foreach ($block in [regex]::Matches((Get-Content -Path $page.FullName -Raw), '(?ims)^``` ?powershell[^\r\n]*\r?\n(?<Code>.*?)^```'))
        {
            $number++
            [pscustomobject]@{ Name = "$($page.Name) #$number"; Code = $block.Groups['Code'].Value }
        }
    }
}

function Start-NotionExample
{
    # The process the examples run in: the built module with answers of its own.
    param ([Parameter(Mandatory = $true)][string]$ModulePath)

    Stop-NotionExample
    # Files an example may read, in a folder of their own.
    $script:folder = [System.IO.Directory]::CreateTempSubdirectory('notion-example-').FullName
    foreach ($name in 'notes.md', 'page.md', 'report.pdf', 'photos/house.png')
    {
        $null = New-Item -Path (Join-Path -Path $script:folder -ChildPath $name) -Value 'Example' -Force
    }
    $script:powershell = [powershell]::Create()
    $script:powershell.Runspace = [runspacefactory]::CreateOutOfProcessRunspace($null)
    $script:powershell.Runspace.Open()
    $null = $script:powershell.AddScript({
            param ($ModulePath, $Folder)

            Set-Location -Path $Folder
            Import-Module -Name $ModulePath -Force
            $global:ConfirmPreference = 'None'

            # What an example may use without setting it.
            $global:pageId = $global:databaseId = $global:blockId = '01234567-89ab-cdef-0123-456789abcdef'

            function global:Read-Host
            {
                param ($Prompt, [switch]$AsSecureString)
                if ($AsSecureString) { ConvertTo-SecureString -String 'not-a-real-token' -AsPlainText -Force } else { 'text' }
            }

            & (Get-Module -Name Notion) {
                # In place of the real command, with its parameters: a wrong one is found here, too.
                $parameters = [System.Management.Automation.ProxyCommand]::GetParamBlock((Get-Command -Name Invoke-NotionApiCall))
                $answer = {
                    $id = '01234567-89ab-cdef-0123-456789abcdef'
                    $text = @(@{
                            type = 'text'; text = @{ content = 'Example'; link = $null }; plain_text = 'Example'; href = $null
                            annotations = @{ bold = $false; italic = $false; strikethrough = $false; underline = $false; code = $false; color = 'default' }
                        })
                    $answer = @{
                        id = $id; parent = @{ type = 'page_id'; page_id = $id }; url = "https://www.notion.so/$id"; public_url = $null
                        created_time = '2025-01-01T08:00:00.000Z'; created_by = @{ object = 'user'; id = $id }
                        last_edited_time = '2025-01-01T08:00:00.000Z'; last_edited_by = @{ object = 'user'; id = $id }
                        archived = $false; in_trash = $false; icon = $null; cover = $null
                    }
                    $answer += switch -Regex ($uri)
                    {
                        '/users' { @{ object = 'user'; type = 'person'; name = 'Example'; avatar_url = $null; person = @{ email = 'user@example.com' } }; break }
                        '/databases/[^/]+/query' { @{ object = 'page'; properties = @{ Name = @{ id = 'title'; type = 'title'; title = $text } } }; break }
                        '/views/[^/]+/queries' { @{ object = 'view_query'; results = @(@{ object = 'page'; id = $id }); has_more = $false }; break }
                        '/views' { @{ object = 'view'; name = 'Open'; type = 'table' }; break }
                        '/data_sources/[^/]+/query' { @{ object = 'page'; properties = @{ Name = @{ id = 'title'; type = 'title'; title = $text } } }; break }
                        '/data_sources/[^/]+/templates' { @{ name = 'Example'; is_default = $true }; break }
                        '/data_sources' { @{ object = 'data_source'; title = $text; description = @(); properties = @{ Name = @{ id = 'title'; name = 'Name'; type = 'title'; title = @{} } } }; break }
                        '/databases' { @{ object = 'database'; title = $text; description = @(); is_inline = $false; data_sources = @(@{ id = $id; name = 'Example' }); properties = @{ Name = @{ id = 'title'; name = 'Name'; type = 'title'; title = @{} }; Aisle = @{ id = 'aisle'; name = 'Aisle'; type = 'select'; select = @{ options = @(@{ id = 'bread'; name = 'Bread'; color = 'red' }) } } } }; break }
                        '/pages/[^/]+/markdown' { @{ object = 'page_markdown'; markdown = '# Example'; truncated = $false; unknown_block_ids = @() }; break }
                        '/file_uploads' { @{ object = 'file_upload'; status = 'uploaded'; filename = 'report.pdf' }; break }
                        '/custom_emojis' { @{ object = 'list'; results = @(@{ id = $id; name = 'bufo'; url = 'https://example.com/bufo.png' }); has_more = $false }; break }
                        '/comments' { @{ object = 'comment'; discussion_id = $id; rich_text = $text }; break }
                        '/blocks' { @{ object = 'block'; type = 'paragraph'; has_children = $false; paragraph = @{ rich_text = $text; color = 'default' } }; break }
                        '/pages/[^/]+/properties/' { @{ object = 'property_item'; type = 'number'; number = 5 }; break }
                        default { @{ object = 'page'; properties = @{ Name = @{ id = 'title'; type = 'title'; title = $text } } } }
                    }
                    $answer | ConvertTo-Json -Depth 20 | ConvertFrom-Json
                }
                $answering = [scriptblock]::Create("[CmdletBinding()]`nparam ($parameters)`n$answer")
                Set-Item -Path function:script:Invoke-NotionApiCall -Value $answering
                # An example that calls it directly finds the exported command, not the one in the module.
                Set-Item -Path function:global:Invoke-NotionApiCall -Value $answering
            }
        }).AddArgument($ModulePath).AddArgument($script:folder)
    $null = $script:powershell.Invoke()
    if ($script:powershell.HadErrors) { throw $script:powershell.Streams.Error[0] }
}

function Invoke-NotionExample
{
    # Runs one example. Returns nothing when it works, else the reason.
    param ([Parameter(Mandatory = $true)][string]$Code, [int]$TimeoutSeconds = 20)

    # Parsed there: only the module's PowerShell knows its classes.
    $script:powershell.Commands.Clear()
    $script:powershell.Streams.ClearStreams()
    $null = $script:powershell.AddScript({
            param ($Code)

            # Connected again for each: one of the examples disconnects.
            & (Get-Module -Name Notion) {
                # An address without a service: no example ever reaches the real Notion.
                $script:NotionApiUri = 'http://localhost:9/v1'
                $script:NotionAPIVersion = '2022-06-28'
                $script:NotionAPIKey = ConvertTo-SecureString -String 'not-a-real-token' -AsPlainText -Force
            }

            $problems = $null
            $ast = [System.Management.Automation.Language.Parser]::ParseInput($Code, [ref]$null, [ref]$problems)
            if ($problems) { return "Not valid PowerShell: $($problems[0].Message)" }

            # Installing something or reading from a vault is not for a test.
            $commands = $ast.FindAll({ $args[0] -is [System.Management.Automation.Language.CommandAst] }, $true)
            if ($commands.Where({ $_.GetCommandName() -match '^(Install-|(Get|Set)-Secret$|\./build\.ps1|dotnet$|git$)' })) { return }

            foreach ($command in $commands)
            {
                $name = $command.GetCommandName()
                if ($name -and -not (Get-Command -Name $name -ErrorAction Ignore)) { return "There is no command '$name'" }
            }
            try
            {
                $output = & ([scriptblock]::Create($Code)) 2>&1 3>$null 4>$null 5>$null 6>$null
                $output.Where({ $_ -is [System.Management.Automation.ErrorRecord] }, 'First').ForEach({ "$_" })
            }
            catch
            {
                "$_"
            }
        }).AddArgument($Code)
    $run = $script:powershell.BeginInvoke()
    if (-not $run.AsyncWaitHandle.WaitOne([timespan]::FromSeconds($TimeoutSeconds)))
    {
        $script:powershell.Stop()
        return "Not finished after $TimeoutSeconds seconds"
    }
    $script:powershell.EndInvoke($run) | Where-Object { $_ } | Select-Object -First 1
}

function Stop-NotionExample
{
    if (-not $script:powershell) { return }
    $script:powershell.Runspace.Dispose()
    $script:powershell.Dispose()
    $script:powershell = $null
    Remove-Item -LiteralPath $script:folder -Recurse -Force -ErrorAction Ignore
    $script:folder = $null
}

Export-ModuleMember -Function *-Notion*
