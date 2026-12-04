// Archive staging. Disable load and keep the inline copy in HubSpotContactSample synchronized.
let
    Token = Text.Trim(ArchiveEncodedPat),
    CheckedToken = if Token = "" or Text.StartsWith(Token, "PASTE_") then
        error "Enter the archive-capable PAT directly in the ArchiveEncodedPat parameter."
        else Token,
    // Agent Chat rejects the seconds-only/Z form accepted by Reports API.
    // Normalize to its documented microsecond precision and numeric UTC offset.
    ArchiveTimestamp = (Value as text) as text => DateTimeZone.ToText(
        DateTimeZone.SwitchZone(DateTimeZone.FromText(Value), 0),
        [Format = "yyyy-MM-dd'T'HH:mm:ss.ffffffzzz", Culture = "en-US"]
    ),
    ArchiveFrom = ArchiveTimestamp(FromUtc),
    ArchiveTo = ArchiveTimestamp(ToUtc),
    FetchPage = (Body as record) as record =>
        let
            Payload = Json.Document(Web.Contents(
                "https://api.livechatinc.com",
                [
                    RelativePath = "v3.6/agent/action/list_archives",
                    Headers = [
                        Authorization = "Basic " & CheckedToken,
                        #"Content-Type" = "application/json"
                    ],
                    Content = Json.FromValue(Body),
                    ManualStatusHandling = {400, 422}
                ]
            )),
            Checked = if Value.Is(Payload, type record) and Record.HasFields(Payload, "error") then
                error "Text rejected the archive request. Check the selected dates and archive access."
                else if Value.Is(Payload, type record) and Record.HasFields(Payload, "chats")
                and Value.Is(Payload[chats], type list) then Payload
                else error "Unexpected List Archives response; no valid chats list."
        in Checked,
    FirstPage = FetchPage([filters = [from = ArchiveFrom, to = ArchiveTo], limit = 100]),
    Pages = List.Generate(
        () => [Page = FirstPage, Seen = {}],
        each [Page] <> null,
        each
            let
                NextRaw = Record.FieldOrDefault([Page], "next_page_id", null),
                Next = if NextRaw = null or NextRaw = "" then null else Text.From(NextRaw),
                Seen = [Seen]
            in if Next = null then [Page = null, Seen = Seen]
                else if List.Contains(Seen, Next) then error "List Archives repeated its pagination cursor."
                else [Page = FetchPage([page_id = Next]), Seen = Seen & {Next}],
        each [Page][chats]
    ),
    Chats = List.Combine(Pages),
    ReadScore = (Object as record) as nullable number =>
        let
            Properties = Record.FieldOrDefault(Object, "properties", []),
            Rating = Record.FieldOrDefault(Properties, "rating", []),
            Score = Record.FieldOrDefault(Rating, "score", null)
        in if Score = null then null else if Score = 0 or Score = 1 then Score
            else error "Unexpected rating.score; expected numeric 0 or 1.",
    Rows = List.Transform(Chats, (Chat) =>
        let
            Thread = Chat[thread],
            Users = Chat[users],
            Customers = List.Select(Users, each Record.FieldOrDefault(_, "type", null) = "customer"),
            Customer = if List.Count(Customers) = 1 then Customers{0} else [],
            CustomerEmailRaw = Record.FieldOrDefault(Customer, "email", null),
            CustomerEmail = if CustomerEmailRaw = null or Text.Trim(CustomerEmailRaw) = "" then null
                else Text.Lower(Text.Trim(CustomerEmailRaw), "en-US"),
            AgentUsers = List.Select(Users, each Record.FieldOrDefault(_, "type", null) = "agent"),
            AgentIds = List.Transform(AgentUsers, each Text.From(_[id])),
            Events = Record.FieldOrDefault(Thread, "events", {}),
            AgentMessages = List.Select(Events, each Record.FieldOrDefault(_, "type", null) = "message"
                and List.Contains(AgentIds, Record.FieldOrDefault(_, "author_id", null))),
            RespondingAgents = List.Distinct(List.Transform(AgentMessages, each Text.From(_[author_id]))),
            AgentName = (Id as text) as text =>
                let Matches = List.Select(AgentUsers, each Text.From(_[id]) = Id),
                    Name = if List.Count(Matches) = 1 then Record.FieldOrDefault(Matches{0}, "name", null) else null
                in if Name = null or Text.Trim(Text.From(Name)) = "" then Id else Text.From(Name),
            ThreadScore = ReadScore(Thread)
        in [
            ChatId = Text.From(Chat[id]),
            ThreadId = Text.From(Thread[id]),
            ThreadCreatedUtc = DateTimeZone.FromText(Thread[created_at]),
            CustomerEmail = CustomerEmail,
            CustomerCount = List.Count(Customers),
            ThreadScore = ThreadScore,
            RespondingAgentCount = List.Count(RespondingAgents),
            SingleRespondingAgentId = if List.Count(RespondingAgents) = 1 then RespondingAgents{0} else null,
            RespondingAgent = if List.Count(RespondingAgents) = 1 then AgentName(RespondingAgents{0})
                else if List.Count(RespondingAgents) = 0 then "Unattributed — no agent message"
                else "Unattributed — multiple responding agents"
        ]
    ),
    Output = Table.FromRecords(Rows, type table [
        ChatId = text, ThreadId = text, ThreadCreatedUtc = datetimezone,
        CustomerEmail = nullable text, CustomerCount = Int64.Type, ThreadScore = nullable number,
        RespondingAgentCount = Int64.Type, SingleRespondingAgentId = nullable text, RespondingAgent = text
    ])
in
    Output
