// Daily total chats from the Text Reports API.
let
    Token = Text.Trim(ArchiveEncodedPat),
    CheckedToken = if Token = "" or Text.StartsWith(Token, "PASTE_") then
        error "Enter the Text PAT in the ArchiveEncodedPat parameter."
        else Token,
    Response = Json.Document(Web.Contents(
        "https://api.livechatinc.com",
        [
            RelativePath = "v3.6/reports/chats/total_chats",
            Headers = [
                Authorization = "Basic " & CheckedToken,
                #"Content-Type" = "application/json"
            ],
            Content = Json.FromValue([
                distribution = "day",
                timezone = "UTC",
                filters = [from = FromUtc, to = ToUtc]
            ])
        ]
    )),
    // Fail on missing/malformed records; do not turn API errors into empty success.
    Records = Response[records],
    Rows = List.Transform(Record.FieldNames(Records), (Period) =>
        let Metrics = Record.Field(Records, Period)
        in [
            Date = Date.FromText(Period, [Format = "yyyy-MM-dd", Culture = "en-US"]),
            TotalChats = Record.FieldOrDefault(Metrics, "total", null),
            ContinuousChats = Record.FieldOrDefault(Metrics, "continuous", null)
        ]
    ),
    Output = Table.FromRecords(
        Rows,
        type table [Date = date, TotalChats = nullable number, ContinuousChats = nullable number]
    ),
    Typed = Table.TransformColumnTypes(Output, {{"TotalChats", Int64.Type}, {"ContinuousChats", Int64.Type}})
in
    Typed
