# Contributing

Please check out common DSC Community [contributing guidelines](https://dsccommunity.org/guidelines/contributing).

## Running the Tests

If want to know how to run this module's tests you can look at the [Testing Guidelines](https://dsccommunity.org/guidelines/testing-guidelines/#running-tests)

## Branch Model

The branch model is based on the [GitFlow](https://nvie.com/posts/a-successful-git-branching-model/) model.

```mermaid
flowchart TD
    B[Dev] --> |Release|A[main]
    C[Features] --> |PreRelease|B
    D[Hotfix] --> |Release|A
    E[Bugfix] --> |PreRelease|B
```

## Releases

Every push to `main` publishes a release to the PowerShell Gallery, every push to `Dev` a prerelease, but only after build and tests are green on Linux, Windows and macOS. So merge into `main` only when everything is green and the version is meant to be released.

The workflows use the built-in token of GitHub Actions; only the key of the Gallery is a secret (`PSGALLERY_API_KEY`). Two things follow from that:

- GitHub refuses the release of a commit that changes files in `.github/workflows` compared to `main`. So a push of such a change to `Dev` publishes no prerelease and its run fails. Bring the change to `main` first.
- The pull request for the changelog needs the setting "Allow GitHub Actions to create and approve pull requests" (Settings, Actions, General).

## GitVersion install

```powershell
    #eventually you need to install the nuget.org source
    #dotnet nuget add source https://api.nuget.org/v3/index.json -n nuget.org

    dotnet tool install --global GitVersion.Tool --version 5.12.0
```

## Manual Build, Import & Connect

```powershell
    # Clone the repository
    #when running the first time you also need to resolve the dependencies
    ./build.ps1 -Tasks build -ResolveDependency
    $version = (dotnet-gitversion.exe /showvariable MajorMinorPatch)
    $ModuleFile = ".\output\module\Notion\$version\Notion.psd1"
    Import-Module $ModuleFile
    # Import-Module Microsoft.PowerShell.PlatyPS -Force
    # New-MarkdownCommandHelp -ModuleInfo (Get-Module Notion) -OutputFolder .\docs -WithModulePage -HelpVersion "$version" -Force
    $BearerToken = Read-Host -Prompt "Enter your Notion Bearer Token" -AsSecureString

    Connect-Notion -BearerToken $BearerToken
```
