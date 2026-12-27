class notion_annotation
# https://developers.notion.com/reference/rich-text#the-annotation-object
{
    [bool] $bold = $false
    [bool] $italic = $false
    [bool] $strikethrough = $false
    [bool] $underline = $false
    [bool] $code = $false
    [notion_color] $color = "default"
    notion_annotation()
    {

    }
    # From names or from an object with the formats
    # [notion_annotation]::new("bold")
    # [notion_annotation]::new(@("bold","code"))
    # [notion_annotation]::new(@{ bold = $true; color = "red" })
    notion_annotation($annotations)
    {
        if (!$annotations)
        {
            return
        }
        if ($annotations -is [string] -or $annotations -is [array])
        {
            foreach ($name in $annotations)
            {
                if ($name -notin @("bold", "italic", "strikethrough", "underline", "code"))
                {
                    throw [System.ArgumentException]::new("Unknown annotation '$name'. Known names: bold, italic, strikethrough, underline, code.")
                }
                $this.$name = $true
            }
            return
        }
        $this.bold = $annotations.bold
        $this.italic = $annotations.italic
        $this.strikethrough = $annotations.strikethrough
        $this.underline = $annotations.underline
        $this.code = $annotations.code
        $given = [string]($annotations.color ?? "default")
        $name = [Enum]::GetNames([notion_color]).Where({ $_ -eq $given }, "First")
        if (-not $name)
        {
            throw [System.ArgumentException]::new("Unknown color '$given'. Known colors: $([Enum]::GetNames([notion_color]) -join ', ').")
        }
        $this.color = $name[0]
    }
    notion_annotation([bool]$bold, [bool]$italic, [bool]$strikethrough, [bool]$underline, [bool]$code, [notion_color]$color)
    {
        $this.bold = $bold
        $this.italic = $italic
        $this.strikethrough = $strikethrough
        $this.underline = $underline
        $this.code = $code
        $this.color = $color
    }

    [string] ToJson([bool]$compress = $false)
    {
        $json = @{
            bold          = $this.bold
            italic        = $this.italic
            strikethrough = $this.strikethrough
            underline     = $this.underline
            code          = $this.code
            color         = $this.color.ToString()
        }
        return $json | ConvertTo-Json -Compress:$compress -EnumsAsStrings
    }

    static [notion_annotation] ConvertFromObject($Value)
    {
        if (!$Value)
        {
            return $null
        }
        return [notion_annotation]::new($Value)
    }

    [PSCustomObject] ToRequest()
    {
        return [PSCustomObject]@{
            bold          = $this.bold
            italic        = $this.italic
            strikethrough = $this.strikethrough
            underline     = $this.underline
            code          = $this.code
            color         = $this.color.ToString()
        }
    }
}
