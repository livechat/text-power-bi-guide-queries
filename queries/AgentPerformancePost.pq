// Agent chat counts from the Text Reports API.
let
    Token = Text.Trim(ArchiveEncodedPat),
    CheckedToken = if Token = "" or Text.StartsWith(Token, "PASTE_") then
        error "Enter the Text PAT in the ArchiveEncodedPat parameter."
        else Token,
    Response = Json.Document(Web.Contents(
        "https://api.livechatinc.com",
        [
            RelativePath = "v3.6/reports/agents/performance",
            Headers = [
                Authorization = "Basic " & CheckedToken,
                #"Content-Type" = "application/json"
            ],
            Content = Json.FromValue([
                timezone = "UTC",
                filters = [from = FromUtc, to = ToUtc]
            ])
        ]
    )),
    Records = Response[records],
    Rows = List.Transform(Record.FieldNames(Records), (Agent) =>
        let Metrics = Record.Field(Records, Agent)
        in [
            Agent = Agent,
            PeriodFrom = FromUtc,
            PeriodTo = ToUtc,
            Chats = Record.FieldOrDefault(Metrics, "chats_count", null),
            FirstResponseChats = Record.FieldOrDefault(Metrics, "first_response_chats_count", null),
            FirstResponseSeconds = Record.FieldOrDefault(Metrics, "first_response_time", null)
        ]
    ),
    Output = Table.FromRecords(
        Rows,
        type table [
            Agent = text, PeriodFrom = text, PeriodTo = text,
            Chats = nullable number, FirstResponseChats = nullable number,
            FirstResponseSeconds = nullable number
        ]
    ),
    Typed = Table.TransformColumnTypes(Output, {{"Chats", Int64.Type}, {"FirstResponseChats", Int64.Type}})
in
    Typed
