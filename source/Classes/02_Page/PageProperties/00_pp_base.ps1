class PagePropertiesBase {
    #https://developers.notion.com/reference/page-property-values
    [string] $id
    [notion_page_property_type] $type

    PagePropertiesBase([notion_page_property_type]$type)
    {
        $this.type = $type
    }

    PagePropertiesBase([string]$id, [notion_page_property_type]$type)
    {
        $this.id = $id
        $this.type = $type
    }

    static [PagePropertiesBase] ConvertFromObject($Value)
    {
        if ($Value -is [PagePropertiesBase]) {
            return $Value
        }
        try {
            return [PagePropertiesBase]::ConvertKnownType($Value)
        }
        catch {
            # One value that cannot be converted must not cost the whole page.
            Write-Error "Page property of type `"$($Value.type)`" could not be converted: $($_.Exception.Message) Its raw data is kept in the property 'raw'." -Category InvalidData -TargetObject $Value -ErrorAction Continue
            return [notion_unsupported_page_property]::ConvertFromObject($Value)
        }
    }

    hidden static [PagePropertiesBase] ConvertKnownType($Value)
    {
        $base_obj = $null
        #TODO: Test if it works for @{}
        if ($value.count -gt 0) {
            switch ($Value.type)
            {
                "button" { $base_obj = [notion_button_page_property]::ConvertFromObject($Value); break }
                "checkbox" { $base_obj = [notion_checkbox_page_property]::ConvertFromObject($Value); break }
                "created_by" { $base_obj = [notion_created_by_page_property]::ConvertFromObject($Value); break }
                "created_time" { $base_obj = [notion_created_time_page_property]::ConvertFromObject($Value); break }
                "date" { $base_obj = [notion_date_page_property]::ConvertFromObject($Value); break }
                "email" { $base_obj = [notion_email_page_property]::ConvertFromObject($Value); break }
                "files" { $base_obj = [notion_files_page_property]::ConvertFromObject($Value); break }
                "formula" { $base_obj = [notion_formula_page_property]::ConvertFromObject($Value); break }
                "last_edited_by" { $base_obj = [notion_last_edited_by_page_property]::ConvertFromObject($Value); break }
                "last_edited_time" { $base_obj = [notion_last_edited_time_page_property]::ConvertFromObject($Value); break }
                "last_visited_time" { $base_obj = [notion_last_visited_time_page_property]::ConvertFromObject($Value); break }
                "location" { $base_obj = [notion_location_page_property]::ConvertFromObject($Value); break }
                "multi_select" { $base_obj = [notion_multi_select_page_property]::ConvertFromObject($Value); break }
                "number" { $base_obj = [notion_number_page_property]::ConvertFromObject($Value); break }
                "people" { $base_obj = [notion_people_page_property]::ConvertFromObject($Value); break }
                "phone_number" { $base_obj = [notion_phone_number_page_property]::ConvertFromObject($Value); break }
                "place" { $base_obj = [notion_place_page_property]::ConvertFromObject($Value); break }
                "relation" { $base_obj = [notion_relation_page_property]::ConvertFromObject($Value); break }
                "rollup" { $base_obj = [notion_rollup_page_property]::ConvertFromObject($Value); break }
                "rich_text" { $base_obj = [notion_rich_text_page_property]::ConvertFromObject($Value); break }
                "select" { $base_obj = [notion_select_page_property]::ConvertFromObject($Value); break }
                "status" { $base_obj = [notion_status_page_property]::ConvertFromObject($Value); break }
                "title" { $base_obj = [notion_title_page_property]::ConvertFromObject($Value); break }
                "url" { $base_obj = [notion_url_page_property]::ConvertFromObject($Value); break }
                "unique_id" { $base_obj = [notion_unique_id_page_property]::ConvertFromObject($Value); break }
                "verification" { $base_obj = [notion_verification_page_property]::ConvertFromObject($Value); break }
                default {
                    Write-Warning "Unknown page property type: `"$($Value.type)`". Its raw data is kept in the property 'raw'."
                    return [notion_unsupported_page_property]::ConvertFromObject($Value)
                }
            }
            $base_obj.id = $Value.id
            $base_obj.type = $Value.type
        }
        return $base_obj
    }
}
