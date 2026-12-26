# https://developers.notion.com/reference/rich-text#mention
enum rich_text_mention_type
# https://developers.notion.com/reference/rich-text#mention
{
    custom_emoji
    database
    date
    link_mention
    link_preview
    page
    template_mention
    # not an API type: stands for every mention type without a class, see rich_text_mention_unsupported
    unsupported
    user
}
