// Read current plan labels using the contact property metadata endpoint.
let
    Token = Text.Trim(HubSpotAccessToken),
    CheckedToken = if Token = "" or Text.StartsWith(Token, "PASTE_") then
        error "Enter the HubSpot service key in the HubSpotAccessToken parameter."
        else Token,
    PlanProperty = Text.Trim(HubSpotPlanProperty),
    Definition = Json.Document(Web.Contents(
        "https://api.hubapi.com",
        [RelativePath = "crm/v3/properties/contacts/" & Uri.EscapeDataString(PlanProperty),
            Headers = [Authorization = "Bearer " & CheckedToken]]
    )),
    Options = if Definition[type] <> "enumeration" or Definition[fieldType] = "checkbox" then
        error "Choose a single-select enumeration contact plan property."
        else Definition[options],
    Rows = List.Transform(Options, each [PlanValue = Text.From(_[value]), PlanName = Text.From(_[label])]),
    Output = Table.FromRecords(Rows, type table [PlanValue = text, PlanName = text]),
    Checked = if Table.RowCount(Table.Distinct(Output, {"PlanValue"})) <> Table.RowCount(Output) then
        error "Duplicate plan values cannot form the plan dimension."
        else Output
in
    Checked
