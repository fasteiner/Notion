# Get a token

The module needs a token to talk to Notion. There are two kinds:

| | Personal access token | Internal connection |
| --- | --- | --- |
| Good for | your own scripts | automations of a team |
| Acts as | you | a bot of its own |
| Sees | all you can see | only pages it was given |
| Who can create it | depends on the plan, see [Notion's table](https://developers.notion.com/guides/connections-and-tokens/personal-access-tokens#who-can-create-pats) | workspace owners |

## Personal access token

1. Open [Personal access tokens](https://www.notion.so/developers/tokens).
2. Select **New token**.
3. Enter a name, select the capability **Notion API** and an expiration.
4. Select **Create token** and copy it. Notion shows it only once.

## Internal connection

1. Open the [Developer portal](https://app.notion.com/developers/connections) and select **New connection**.
2. Enter a name, select **API token** as the authentication method, then **Create connection**.
3. On the tab **Configuration**, copy the **API token** and choose what the connection may do: read, update and insert content, comments, user information.
4. On the tab **Content access**, select **Edit access** and choose the pages and databases. Pages below them are included.

You can also give access from a page: menu **•••** > **Connections** > **Add connection**.

![The menu of a page: Connections, then the active connection](./Integration04.png)

## Connect

```powershell
$token = Read-Host -Prompt 'Notion token' -AsSecureString
Connect-Notion -BearerToken $token
```

The token stays in memory for this session only.

## For scripts that run on their own

Never write the token into a script. Keep it in a vault, for example with [SecretManagement](https://learn.microsoft.com/powershell/utility-modules/secretmanagement/overview):

```powershell
# Once
Set-Secret -Name NotionToken -Secret (Read-Host -Prompt 'Notion token' -AsSecureString)

# In the script
Connect-Notion -BearerToken (Get-Secret -Name NotionToken)
```

If a token was shown to someone else, revoke it in Notion and create a new one.
