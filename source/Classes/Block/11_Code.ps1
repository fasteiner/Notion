class code_structure
{
    #TODO: definition correct?
    [rich_text[]] $caption
    [rich_text[]] $rich_text
    #TODO: make sure this is only modified by the setLanguage method
    [string] $private:language

    code_structure()
    {

    }

    code_structure($text, [string] $language)
    {
        if (-not [code_structure]::IsValidLanguage($language))
        {
            throw "Invalid language: $language"
        }
        $this.rich_text = [rich_text]::ConvertFromObjects($text)
        $this.language = $language.ToLowerInvariant()
    }

    code_structure($text, $caption, [string] $language)
    {
        if (-not [code_structure]::IsValidLanguage($language))
        {
            throw "Invalid language: $language"
        }
        $this.rich_text = [rich_text]::ConvertFromObjects($text)
        $this.caption = [rich_text]::ConvertFromObjects($caption)
        $this.language = $language.ToLowerInvariant()
    }

    # The API reference lists fewer languages than the API accepts and returns,
    # the complete list is part of the official SDK (LanguageRequest).
    static [bool] IsValidLanguage([string]$language)
    {
        $validLanguages = @(
            "abap", "abc", "agda", "arduino", "ascii art", "assembly", "bash", "basic", "bnf", "c", "c#", "c++",
            "clojure", "coffeescript", "coq", "css", "dart", "dhall", "diff", "docker", "ebnf", "elixir", "elm",
            "erlang", "f#", "flow", "fortran", "gherkin", "glsl", "go", "graphql", "groovy", "haskell", "hcl", "html",
            "idris", "java", "javascript", "json", "julia", "kotlin", "latex", "less", "lisp", "livescript",
            "llvm ir", "lua", "makefile", "markdown", "markup", "mathematica", "matlab", "mermaid", "nix",
            "notion formula", "objective-c", "ocaml", "pascal", "perl", "php", "plain text", "powershell", "prolog",
            "protobuf", "purescript", "python", "r", "racket", "reason", "ruby", "rust", "sass", "scala", "scheme",
            "scss", "shell", "smalltalk", "solidity", "sql", "swift", "toml", "typescript", "vb.net", "verilog",
            "vhdl", "visual basic", "webassembly", "xml", "yaml", "java/c/c++/c#"
        )
        return $validLanguages -contains $language
    }

    [string] getLanguage()
    {
        return $this.language
    }

    setLanguage([string] $language)
    {
        if (-not [code_structure]::IsValidLanguage($language))
        {
            throw "Invalid language: $language"
        }
        $this.language = $language.ToLowerInvariant()
    }

    static [code_structure] ConvertFromObject($Value)
    {
        $code_structure = [code_structure]::new()
        $code_structure.caption = [rich_text]::ConvertFromObjects($Value.caption)
        $code_structure.rich_text = [rich_text]::ConvertFromObjects($Value.rich_text)
        # Not validated: a language that is new in Notion must not make the block unreadable
        $code_structure.language = $Value.language
        return $code_structure
    }
}
class notion_code_block : notion_block
# https://developers.notion.com/reference/block#code
{
    [notion_blocktype] $type = "code"
    [code_structure] $code

    notion_code_block()
    {
        $this.code = [code_structure]::new()
    }

    notion_code_block($text, [string] $language)
    {
        $this.code = [code_structure]::new($text, $language)
    }

    notion_code_block($text, $caption, [string] $language)
    {
        $this.code = [code_structure]::new($text, $caption, $language)
    }

    [string] getLanguage()
    {
        return $this.code.getLanguage()
    }

    setLanguage([string] $language)
    {
        if (-not [code_structure]::IsValidLanguage($language))
        {
            throw "Invalid language: $language"
        }
        $this.code.setLanguage($language)
    }

    static [notion_code_block] ConvertFromObject($Value)
    {
        $code_Obj = [notion_code_block]::new()
        $code_Obj.code = [code_structure]::ConvertFromObject($Value.code)
        return $code_Obj
    }
}
