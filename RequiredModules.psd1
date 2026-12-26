@{
    <#
        This is only required if you need to use the method PowerShellGet & PSDepend
        It is not required for PSResourceGet or ModuleFast (and will be ignored).
        See Resolve-Dependency.psd1 on how to enable methods.
    #>
    #PSDependOptions             = @{
    #    AddToPath  = $true
    #    Target     = 'output\RequiredModules'
    #    Parameters = @{
    #        Repository = 'PSGallery'
    #    }
    #}

    InvokeBuild                 = '5.14.23'
    PSScriptAnalyzer            = '1.25.0'
    Pester                      = '6.0.0-alpha5' # with 6.3.0 the test files fail to import the module again (type accelerators)
    ModuleBuilder               = '3.2.18'
    ChangelogManagement         = '3.1.0'
    Sampler                     = '0.120.1'
    'Sampler.GitHubTasks'       = '0.5.0'
    MarkdownLinkCheck           = '0.2.0'
    'DscResource.Common'        = '0.24.6'
    'DscResource.Test'          = '0.20.0'
    'DscResource.AnalyzerRules' = '0.2.0'
    xDscResourceDesigner        = '1.13.0.0'
    'DscResource.DocGenerator'  = '0.13.0'
    'PlatyPS'                   = '0.14.2'
}
