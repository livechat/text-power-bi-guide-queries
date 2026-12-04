# Text and HubSpot Power BI files

Power Query files and a Power BI template that compare Text chat ratings with customer data from HubSpot, such as the customer's plan, in Power BI.

This repository stores the files the guide uses. See the [full setup guide](https://www.text.com/docs/guides/power-bi-report) for the steps.

## Files

| File                                         | Use it to                                                                                                                |
| -------------------------------------------- | ------------------------------------------------------------------------------------------------------------------------ |
| [`TextHubSpot.pbit`](TextHubSpot.pbit) | Open the complete report in Power BI Desktop for Windows. It contains the queries, relationships, and four report pages. |
| [`queries/`](queries/)                       | Build the same model in the Power BI service, for example on a Mac. It holds nine `.pq` files, one for each query.       |

## Download the files

Open a file and select **Download raw file**, or select **Code → Download ZIP** to get everything at once. If you prefer, clone the repository. The Power BI service can't import `.pbit` files, so use the `.pq` files there.

## Parameters

Both options ask for the same four parameters. The guide explains how to get each value.

| Parameter             | Description                                                                 |
| --------------------- | --------------------------------------------------------------------------- |
| `ArchiveEncodedPat`   | Base64-encoded credential from Text, without the `Basic` prefix.            |
| `HubSpotAccessToken`  | HubSpot service key, without the `Bearer` prefix.                           |
| `HubSpotPlanProperty` | Internal name of the HubSpot dropdown contact property that holds the plan. |
| `LastNDays`           | Number of whole UTC days the report covers, ending yesterday.               |

The files contain no credentials. Power BI stores the values you enter inside your own report, so keep any `.pbix` file you save private.

## License

Licensed under the [MIT License](LICENSE.md).

---

See the full [Text documentation reference](https://www.text.com/docs).
