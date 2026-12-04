# Set up the Text + HubSpot model in Power BI

## Prepare your accounts

- Create a Text personal access token with `reports_read` and `chats--access:ro`. Use `chats--all:ro` in place of `chats--access:ro` if you need archives across all groups and have the appropriate access. Copy the Base64-encoded value for `ArchiveEncodedPat`. [Text personal access tokens](https://www.text.com/docs/authentication/personal-access-tokens)
- Create a HubSpot service key with `crm.objects.contacts.read` and `crm.schemas.contacts.read`. Use the key for `HubSpotAccessToken` and the internal name of your single-select HubSpot contact plan property for `HubSpotPlanProperty`. [HubSpot service keys](https://developers.hubspot.com/docs/apps/developer-platform/build-apps/authentication/account-service-keys)
- Confirm that your organization permits using Text customer emails to look up HubSpot contacts. Enter credentials directly in Power BI.

## Use the template in Power BI Desktop

1. Open [TextHubSpot_v2.pbit](TextHubSpot_v2.pbit) and enter the three values above plus `LastNDays`, the number of whole UTC days to report through yesterday.
2. Set both Web connections to **Anonymous** authentication and **Organizational** privacy, then refresh. The queries supply the authorization headers.
3. If you publish to a Power BI workspace, [configure cloud refresh](#configure-cloud-refresh).

## Build the model in the Power BI service

Use a workspace that supports creating and editing Import semantic models in the service. [Microsoft web modeling instructions](https://learn.microsoft.com/en-us/power-bi/transform-model/service-edit-data-models)

### Create the queries

1. In the Power BI service choose **Create → Get data → Blank query** in your workspace. Enter `#table(type table [Setup = text], {})` as the initial expression. Use gateway **(none)**. If you need a saved model to configure connections first, create it with this temporary query, then open the model, switch to **Editing**, and choose **Transform data**.
2. In Power Query use **Home → Manage parameters → New parameter** for the four required parameters: **ArchiveEncodedPat**, **HubSpotAccessToken** and **HubSpotPlanProperty** with **Type** set to **Text**, and **LastNDays** with **Type** set to **Decimal number**. Check **Required** for each, then enter its **Current Value**. Enter credentials directly in Power BI. **LastNDays** is the number of whole UTC days to report, ending yesterday; for example, `7`. [Microsoft parameter guide](https://learn.microsoft.com/en-us/power-query/power-query-query-parameters)
   Then add two blank queries named **FromUtc** and **ToUtc**. In **Advanced editor**, replace each expression with the contents of [FromUtc.pq](queries/FromUtc.pq) and [ToUtc.pq](queries/ToUtc.pq). They compute the date range from **LastNDays**, so create them as queries, not parameters. Right-click each one and click **Enable load** to clear its checkmark.
3. Rename the initial query to **ArchiveRatingSample**. Open **Advanced editor** and replace its full expression with the contents of the corresponding file below. Back in the left **Queries** pane, right-click **ArchiveRatingSample** and click **Enable load** to clear its checkmark. It remains available to **RatingThreads** without loading as a separate table. Add a blank query for each other file and use the exact query name in the table. You can also duplicate a query and replace its entire expression. Check **Enable load** for each of the six report tables. [Microsoft Power Query guide](https://learn.microsoft.com/en-us/power-query/diagram-view#enable-load)

   | Query | Enable load |
   | --- | --- |
   | [ArchiveRatingSample](queries/ArchiveRatingSample.pq) | Off |
   | [RatingThreads](queries/RatingThreads.pq) | On |
   | [HubSpotContactSample](queries/HubSpotContactSample.pq) | On |
   | [HubSpotPlanOptions](queries/HubSpotPlanOptions.pq) | On |
   | [TotalChatsPost](queries/TotalChatsPost.pq) | On |
   | [RatingsPost](queries/RatingsPost.pq) | On |
   | [AgentPerformancePost](queries/AgentPerformancePost.pq) | On |

4. For the two Web roots, use **Anonymous**, **Organizational** and gateway **(none)**. If the editor cannot create a personal cloud connection, map it in the saved semantic model settings and return to **Transform data**, or select an existing approved connection in **Manage connections**. The query intentionally sends distinct Text customer emails to HubSpot. Both connections must permit the transfer. [Microsoft connection limitations in the web editor](https://learn.microsoft.com/en-us/power-bi/transform-model/service-edit-data-models#considerations-with-the-power-query-editor)
5. Select **Create a semantic model only** or **Save** in the model’s Power Query editor. Wait for import to finish. Verify six loaded tables and review **Refresh history** for the completed model import. If save fails, choose **Continue editing** and check **Show details** to diagnose the error before retrying.

### Relate plans to ratings

In the semantic model editor, open **Manage relationships** and check for the two links below. Power BI can detect relationships when it loads data. Edit any existing link that needs correction and use **New relationship** for a missing link. Verify that both links are **Many to one (*:1)** as listed below, with **Single** cross-filter direction and **Active** status. [Microsoft semantic model options](https://learn.microsoft.com/en-us/power-bi/transform-model/service-model-options)

| From (many) | To (one) | Filter flows |
| --- | --- | --- |
| `RatingThreads.EmailKey` | `HubSpotContactSample.EmailKey` | Contacts → threads |
| `HubSpotContactSample.PlanValue` | `HubSpotPlanOptions.PlanValue` | Plan options → contacts |

Remove any automatically inferred relationships among these six tables that differ from the two above. The three Text Reports API tables are independent. If desired, hide the two EmailKey fields, the contact ID and the single responding agent ID in the report field list. Hiding fields does not restrict access to the underlying model.

### Build the four-page report

1. From the semantic model select **New report**. Create the following pages. In the date field menu choose the plain **Date** field if Power BI offers a hierarchy.

   | Page | Visual | Fields |
   | --- | --- | --- |
   | **Total chats — UTC** | Clustered column chart | X-axis `TotalChatsPost.Date`, Y-axis Sum of `TotalChatsPost.TotalChats`. Sort Date ascending. |
   | **Ratings — UTC** | Table | `RatingsPost.Date`, Sum of `RatingsPost.Good` and Sum of `RatingsPost.Bad` |
   | **Agent performance** | Table | `AgentPerformancePost.Agent` and Sum of `AgentPerformancePost.Chats` |
   | **HubSpot plan ratings** | Two clustered column charts and a slicer | Use the fields below. |

2. On **HubSpot plan ratings**, put `RatingThreads.RespondingAgent` on both X-axes. On the top chart add Sum of `RatingThreads.PositiveRatings` and Sum of `RatingThreads.NegativeRatings` to the Y-axis. Rename the series **Good** and **Bad** for this visual and show the legend. With the top chart selected, open **Format visual → Visual → Columns**. Under **Apply settings to**, select the **Good** series, then choose **Color → More colors** and enter `#2E7D32`. Repeat for the **Bad** series with `#C62828`. [Microsoft visual formatting guide](https://learn.microsoft.com/en-us/power-bi/visuals/service-getting-started-with-color-formatting-and-axis-properties)
3. Select the lower chart and add `RatingThreads.Score` to the **Y-axis** in **Build visual**. Open the menu next to **Sum of Score** in the Y-axis field list and choose **Average**. The field should now read **Average of Score**. Under **Format visual → General → Data format**, select that field and format it as a percentage. The average of 1 and 0 excludes blank scores and equals Good ÷ (Good + Bad). Set the percentage axis range to 0–100% if desired. [Microsoft aggregation guide](https://learn.microsoft.com/en-us/power-bi/create-reports/service-aggregates#change-how-a-numeric-field-is-aggregated)
4. Add a slicer using `HubSpotPlanOptions.PlanName`. In report **Editing** view, select the slicer on the canvas. In the report menu bar, open **Visual interactions** and turn on **Edit interactions**. Above each chart, confirm that the **Filter** (funnel) icon is selected, then turn **Edit interactions** off. Check a known plan against the current HubSpot contact values and Text thread ratings, then clear the selection and save the report to the workspace. [Microsoft visual interactions guide](https://learn.microsoft.com/en-us/power-bi/create-reports/service-reports-visual-interactions?tabs=powerbi-service)

## Configure cloud refresh

1. In the workspace, open **Settings** for the semantic model. Under **Gateway and cloud connections**, map `https://api.livechatinc.com` and `https://api.hubapi.com` to cloud connections. Use **Anonymous** authentication and **Organizational** privacy for both. [Microsoft cloud connections guide](https://learn.microsoft.com/en-us/power-bi/connect-data/service-connect-cloud-data-sources)
2. Run **Refresh now** and confirm the run completed under **Refresh history**.
3. To refresh automatically, enable scheduled refresh, choose a time and timezone, and verify the first scheduled run in **Refresh history**. Each refresh recalculates the date window from `LastNDays`. [Microsoft scheduled refresh guide](https://learn.microsoft.com/en-us/power-bi/connect-data/refresh-scheduled-refresh)
