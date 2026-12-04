// Daily chat ratings from the Text Reports API.
let
    Token = Text.Trim(ArchiveEncodedPat),
    CheckedToken = if Token = "" or Text.StartsWith(Token, "PASTE_") then
        error "Enter the Text PAT in the ArchiveEncodedPat parameter."
        else Token,
    Response = Json.Document(Web.Contents("https://api.livechatinc.com", [
        RelativePath = "v3.6/reports/chats/ratings",
        Headers = [Authorization = "Basic " & CheckedToken, #"Content-Type" = "application/json"],
        Content = Json.FromValue([distribution = "day", timezone = "UTC", filters = [from = FromUtc, to = ToUtc]])
    ])),
    Records = Response[records],
    Rows = List.Transform(Record.FieldNames(Records), (Period) =>
        let Metrics = Record.Field(Records, Period)
        in [
            Date = Date.FromText(Period, [Format = "yyyy-MM-dd", Culture = "en-US"]),
            Chats = Record.FieldOrDefault(Metrics, "chats", null),
            Good = Record.FieldOrDefault(Metrics, "good", null),
            Bad = Record.FieldOrDefault(Metrics, "bad", null)
        ]
    ),
    Output = Table.FromRecords(Rows, type table [Date = date, Chats = nullable number, Good = nullable number, Bad = nullable number]),
    Typed = Table.TransformColumnTypes(Output, {{"Chats", Int64.Type}, {"Good", Int64.Type}, {"Bad", Int64.Type}})
in
    Typed
