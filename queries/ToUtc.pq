// Computed from LastNDays: end of yesterday (UTC).
let
    Days = if LastNDays = null or LastNDays < 1 then
        error "LastNDays must be a whole number of at least 1."
        else Number.RoundDown(LastNDays),
    // Whole UTC days, ending yesterday (today is still incomplete).
    TodayUtc = DateTime.Date(DateTimeZone.RemoveZone(DateTimeZone.SwitchZone(DateTimeZone.UtcNow(), 0))),
    Result = Date.ToText(Date.AddDays(TodayUtc, -1), [Format = "yyyy-MM-dd", Culture = "en-US"]) & "T23:59:59Z"
in
    Result
