// Current thread ratings with one row per chat ID and thread ID.
let
    Source = ArchiveRatingSample,
    Identity = Table.AddColumn(Source, "IdentityStatus", each
        if [CustomerCount] <> 1 then "Review customer identity"
        else if [CustomerEmail] = null then "Missing confirmed email"
        else "Confirmed customer email", type text),
    WithEmailKey = Table.AddColumn(Identity, "EmailKey", each
        if [IdentityStatus] = "Confirmed customer email" then [CustomerEmail] else null, type nullable text),
    Selected = Table.SelectColumns(WithEmailKey, {
        "ChatId", "ThreadId", "ThreadCreatedUtc", "EmailKey", "ThreadScore",
        "SingleRespondingAgentId", "RespondingAgent", "RespondingAgentCount", "IdentityStatus"
    }),
    Renamed = Table.RenameColumns(Selected, {{"ThreadScore", "Score"}}),
    // Exact duplicates can arise from repeated archive results, but conflicting
    // versions of one thread must be investigated before producing a metric.
    DistinctRows = Table.Buffer(Table.Distinct(Renamed)),
    Checked = if Table.RowCount(Table.Distinct(DistinctRows, {"ChatId", "ThreadId"})) <> Table.RowCount(DistinctRows)
        then error "Conflicting archive rows for one chat/thread; review before counting ratings."
        else DistinctRows,
    Utc = Table.TransformColumns(Checked, {{"ThreadCreatedUtc", each DateTimeZone.RemoveZone(DateTimeZone.SwitchZone(_, 0)), type datetime}}),
    Typed = Table.TransformColumnTypes(Utc, {{"Score", Int64.Type}}),
    Rated = Table.AddColumn(Typed, "RatedThreads", each if [Score] = null then 0 else 1, Int64.Type),
    Positive = Table.AddColumn(Rated, "PositiveRatings", each if [Score] = 1 then 1 else 0, Int64.Type),
    Negative = Table.AddColumn(Positive, "NegativeRatings", each if [Score] = 0 then 1 else 0, Int64.Type)
in
    Negative
