// Computed from LastNDays: start of the first of the last N whole UTC days.
let
    Days = if LastNDays = null or LastNDays < 1 then
        error "LastNDays must be a whole number of at least 1."
        else Number.RoundDown(LastNDays),
    // Whole UTC days, ending yesterday (today is still incomplete).
    TodayUtc = DateTime.Date(DateTimeZone.RemoveZone(DateTimeZone.SwitchZone(DateTimeZone.UtcNow(), 0))),
    Result = Date.ToText(Date.AddDays(TodayUtc, -Days), [Format = "yyyy-MM-dd", Culture = "en-US"]) & "T00:00:00Z"
in
    Result
