
Option Explicit

' ============================================================
' PEExcel Ribbon
' ============================================================

Private Const MENU_NS As String = _
    "http://schemas.microsoft.com/office/2009/07/customui"

Private Const VARIANT_MENU_NS As String = _
    "http://schemas.microsoft.com/office/2006/01/customui"

Public myRibbon As IRibbonUI
Public gApp As CAppEvents

Private variantHeaders() As String


' ============================================================
' 1. INITIALIZATION & REFRESH
' ============================================================

Public Sub captureRibbonUI(ribbon As IRibbonUI)
    Set myRibbon = ribbon

    InitAppEvents
    LoadVariantHeaders
End Sub

Public Sub InitAppEvents()
    Set gApp = New CAppEvents
    Set gApp.App = Application
End Sub

Public Sub RefreshRibbon()
    On Error Resume Next
    RefreshBalanceButtons
    If Not myRibbon Is Nothing Then myRibbon.Invalidate
    On Error GoTo 0
End Sub


' ============================================================
' 2. VARIANTEN LADEN - bewährte Header-Implementierung
' ============================================================

Public Sub LoadVariantHeaders()
    Dim temp As Variant
    Dim i As Long

    temp = GetVariantHeaders(include_default:=True)

    ReDim variantHeaders(LBound(temp) To UBound(temp))

    For i = LBound(temp) To UBound(temp)
        variantHeaders(i) = CStr(temp(i))
    Next i
End Sub

Public Sub BuildVariantLoadMenuV2( _
    control As IRibbonControl, _
    ByRef returnedVal)

    Dim i As Long
    Dim xml As String

    On Error GoTo EH

    ' Bei jedem Öffnen die aktuellen Spalten ermitteln.
    LoadVariantHeaders

    xml = "<menu xmlns='" & VARIANT_MENU_NS & "'>"

    For i = LBound(variantHeaders) To UBound(variantHeaders)
        xml = xml & _
            "<button id='variant_" & i & "' " & _
            "label='" & XmlAttr(variantHeaders(i)) & "' " & _
            "tag='" & XmlAttr(variantHeaders(i)) & "' " & _
            "onAction='OnVariantMenuClick'/>"
    Next i

    returnedVal = xml & "</menu>"
    Exit Sub

EH:
    returnedVal = _
        "<menu xmlns='" & VARIANT_MENU_NS & "'>" & _
        "<button id='variantError' " & _
        "label='(Varianten nicht verfügbar)' enabled='false'/>" & _
        "</menu>"

    Log_Warn "Ribbon", _
        "Variantenmenü konnte nicht erstellt werden: " & _
        Err.Description
End Sub

Public Sub OnVariantMenuClick(control As IRibbonControl)
    On Error GoTo EH

    load_IN_Column CStr(control.Tag)

    RefreshRibbon
    Exit Sub

EH:
    MsgBox "Variante konnte nicht geladen werden:" & _
        vbCrLf & Err.Description, vbExclamation
End Sub

Public Sub RibbonExportTimeSeries()
    Dim cols As Collection

    Set cols = SelectSIMExportCols()
    If cols Is Nothing Then Exit Sub

    Export_Timestep_Data selectedSimCols:=cols
End Sub

' ============================================================
' 3. VARIANTENVERWALTUNG - zentraler Tag-Dispatcher
' ============================================================

Public Sub OnScenarioAction(control As IRibbonControl)
    On Error GoTo EH

    Select Case LCase$(Trim$(CStr(control.Tag)))

        Case "save_new"
            saveVariant.ProjectName.value = Range("ka_projektname")
            saveVariant.VariantName.value = "Neue Variante"
            saveVariant.Show
            
        Case "base_comparison"
            RibbonCreateBaseComparison
    
        Case "save_current"
            CallSave

        Case "export_timeseries"
            RibbonExportTimeSeries
            
        Case "simulate"
            SimulateSelectedScenarios

        Case "compare"
            CompareSelectedScenarios

        Case "apply_input"
            ApplyCurrentInputToScenarios

        Case "delete"
            DeleteSelectedScenarios

        Case "export"
            ExportSelectedScenarios

        Case "import"
            ImportDialog

        Case Else
            Err.Raise vbObjectError + 33100, _
                "OnScenarioAction", _
                "Unbekannter Ribbon-Befehl: " & control.Tag
    End Select

    RefreshRibbon
    Exit Sub

EH:
    MsgBox "Ribbon-Aktion fehlgeschlagen:" & vbCrLf & _
        Err.Description, vbExclamation
End Sub

' ============================================================
' VARIANTEN SIMULIEREN
' ============================================================

Public Sub SimulateSelectedScenarios()
    Dim selected As Collection

    Set selected = SelectScenarios( _
        dialogTitle:="Varianten simulieren")

    If selected Is Nothing Then Exit Sub

    SimulateScenarioColumns selected
End Sub


' Gemeinsame Routine, auch für die Simulation nach
' der Übernahme von Eingaben.

Public Sub SimulateScenarioColumns( _
    ByVal selected As Collection)

    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope
    Dim col As Variant
    Dim errNum As Long
    Dim errText As String

    If selected Is Nothing Then Exit Sub
    If selected.count = 0 Then Exit Sub

    On Error GoTo EH

    Set appGuard = b_AppState.BeginFastMode( _
        "Varianten simulieren")
    Set logScope = Log_Begin("Varianten simulieren")

    ' Rebuild destinations once for this batch.
    ClearStageTargetCache
    For Each col In selected
        Log_Info "Simulation", CStr(col)
        
        load_IN_Column CStr(col), _
            overwriteMode:="yes_all", _
            reuseCache:=True
    Next col

    Log_Info "Result", _
        selected.count & " Varianten verarbeitet."

CleanExit:
    If errNum <> 0 Then
        Err.Raise errNum, "SimulateScenarioColumns", errText
    End If

    RefreshRibbon
    Exit Sub

EH:
    errNum = Err.Number
    errText = Err.Description
    Resume CleanExit
End Sub


' ============================================================
' VARIANTEN VERGLEICHEN
' ============================================================

Public Sub CompareSelectedScenarios()
    Dim selectionRange As Range
    Dim previous As New Collection
    Dim selected As Collection
    Dim cell As Range
    Dim i As Long

    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope

    ' Benannter, einspaltiger Speicherbereich
    ' auf dem Variantenblatt.
    Set selectionRange = ThisWorkbook.names( _
        "comparison_selected_variants").RefersToRange

    If selectionRange.Columns.count <> 1 Then
        Err.Raise vbObjectError + 33201, , _
            "comparison_selected_variants muss einspaltig sein."
    End If

    ' Bisherige Auswahl als Vorauswahl übernehmen.
    For Each cell In selectionRange.Cells
        If Len(Trim$(CStr(cell.Value2))) > 0 Then
            previous.Add CStr(cell.Value2)
        End If
    Next cell

    Set selected = SelectScenarios( _
        preselected:=previous, _
        dialogTitle:="Varianten vergleichen")

    If selected Is Nothing Then Exit Sub

    If selected.count < 2 Then
        MsgBox "Bitte mindestens zwei Varianten auswählen.", _
            vbExclamation
        Exit Sub
    End If

    If selected.count > selectionRange.Rows.count Then
        Err.Raise vbObjectError + 33202, , _
            "Der Vergleichsbereich ist zu klein."
    End If

    Set appGuard = b_AppState.BeginFastMode( _
        "Variantenvergleich")
    Set logScope = Log_Begin("Variantenvergleich")

    ' Alte Auswahl vollständig entfernen.
    selectionRange.ClearContents

    ' Neue Auswahl in bestehender Reihenfolge speichern.
    For i = 1 To selected.count
        selectionRange.Cells(i, 1).Value2 = _
            CStr(selected(i))
    Next i

    Log_Info "Comparison", _
        selected.count & " Varianten ausgewählt."

    ' Zum Variantenblatt wechseln.
    s_Scenarios.Activate
End Sub



' ============================================================
' VARIANTEN EXPORTIEREN
' ============================================================

Public Sub ExportSelectedScenarios()
    Dim selected As Collection

    Set selected = SelectScenarios( _
        dialogTitle:="Varianten exportieren")

    If selected Is Nothing Then Exit Sub

    ExportProject selected
End Sub


Private Sub RibbonExportScenarios()
    Dim selected As Collection

    Set selected = SelectScenarios( _
        dialogTitle:="Varianten exportieren")

    If selected Is Nothing Then Exit Sub

    ExportProject selected
End Sub


' ============================================================
' 4. NAVIGATION
' ============================================================

Private Sub NavigateTo(ByVal rangeName As String)
    With Range(rangeName).Parent
        If .Visible <> xlSheetVisible Then
            .Visible = xlSheetVisible
        End If
        .Activate
    End With
End Sub

Public Sub call_Goto_start(control As IRibbonControl)
    NavigateTo "version"
    Splashscreen.Show
End Sub

Public Sub call_Goto_district(control As IRibbonControl)
    NavigateTo "ka_projektname"
End Sub

Public Sub call_Goto_weather(control As IRibbonControl)
    NavigateTo "weather_1"
End Sub

Public Sub call_Goto_hull(control As IRibbonControl)
    NavigateTo "page_anchor_hull"
End Sub

Public Sub call_Goto_heating(control As IRibbonControl)
    NavigateTo "page_anchor_heat"
End Sub

Public Sub call_Goto_cooling(control As IRibbonControl)
    NavigateTo "page_anchor_cooling"
End Sub

Public Sub call_Goto_ventilation(control As IRibbonControl)
    NavigateTo "page_anchor_ventilation"
End Sub

Public Sub call_Goto_dhw(control As IRibbonControl)
    NavigateTo "page_anchor_dhw"
End Sub

Public Sub call_Goto_pv(control As IRibbonControl)
    NavigateTo "page_anchor_pv"
End Sub

Public Sub call_Goto_flex(control As IRibbonControl)
    NavigateTo "page_anchor_flex"
End Sub

Public Sub call_Goto_mobility(control As IRibbonControl)
    NavigateTo "page_anchor_mobility"
End Sub

Public Sub call_Goto_emissions(control As IRibbonControl)
    NavigateTo "page_anchor_emissions"
End Sub

Public Sub call_Goto_usage(control As IRibbonControl)
    NavigateTo "page_anchor_usage"
End Sub



' ============================================================
' 5. DYNAMISCHE LABELS
' ============================================================

Public Sub GetProjectName( _
    control As IRibbonControl, ByRef Label)
    
    Label = ChrW(&HD83C) & ChrW(&HDFD9) & " " & _
            SafeNameValue("project_name")
End Sub

Public Sub GetScenarioName( _
    control As IRibbonControl, ByRef Label)

    Label = "Var: " & _
        SafeNameValue("project_scenario_name")
End Sub


Public Sub GetCurrentVariantLabel( _
    control As IRibbonControl, ByRef Label)

    Dim scenarioName As String
    scenarioName = SafeNameValue("project_scenario_name")

    If Len(Trim$(scenarioName)) = 0 Then
        Label = "Variante laden"
    Else
        Label = scenarioName
    End If
End Sub

Public Sub GetCreationDateLabel( _
    control As IRibbonControl, ByRef Label)

    Dim v As String
    v = SafeNameValue("project_creation_date")

    If Len(Trim$(v)) = 0 Then
        Label = "Erstellt: –"
    ElseIf IsDate(v) Then
        Label = "Erstellt: " & Format$(CDate(v), "dd.mm.yyyy")
    Else
        Label = "Erstellt: " & v
    End If
End Sub

Public Sub GetToolVersionLabel( _
    control As IRibbonControl, ByRef Label)

    Label = "Tool: " & SafeNameValue("tool_version")
End Sub

Private Function FormatBalance( _
    ByVal varName As String, _
    ByVal unit As String) As String

    Dim v As String
    v = SafeNameValue(varName)

    If IsNumeric(v) Then
        FormatBalance = Format$(CDbl(v), "0.0") & " " & unit
    Else
        FormatBalance = "– " & unit
    End If
End Function

Public Sub OnBalanceClick(control As IRibbonControl)
    Dim target As String

    Select Case control.Tag
        Case "PEI"
            target = "C131"
        Case "GWP"
            target = "C157"
        Case Else
            Exit Sub
    End Select

    Application.GoTo _
        o_Results.Range(target), _
        Scroll:=True
End Sub


Public Sub RefreshBalanceButtons()
    If myRibbon Is Nothing Then
        Debug.Print "Ribbon nicht initialisiert!"
        Exit Sub
    End If

    myRibbon.InvalidateControl "PEIBalanceButton"
    myRibbon.InvalidateControl "GWPBalanceButton"
End Sub


' ============================================================
' NACHWEIS LABELS
' ============================================================

Public Sub GetPEIBalance( _
    control As IRibbonControl, ByRef Label)

    Label = ChrW(&H2696) & " " & _
        FormatProofValue("PEI_balance", "kWh/m²a")
End Sub

Public Sub GetGWPBalance( _
    control As IRibbonControl, ByRef Label)

    Label = ChrW(&H2601) & " " & _
        FormatProofValue("GWP_lc_total", "kg CO2eq/m²")
End Sub

Public Sub GetPEQStatus( _
    control As IRibbonControl, ByRef Label)

    Label = ProofStatusLabel( _
        "PEQ", "declaration_achieved_ped", False)
End Sub

Public Sub GetPEQMStatus( _
    control As IRibbonControl, ByRef Label)

    Label = ProofStatusLabel( _
        "PEQ+M", "declaration_achieved_pedm", True)
End Sub

Public Sub GetKNPEQStatus( _
    control As IRibbonControl, ByRef Label)

    Label = ProofStatusLabel( _
        "KNPEQ", "declaration_achieved_cnped", True)
End Sub


Private Function FormatProofValue( _
    ByVal varName As String, _
    ByVal unit As String) As String

    Dim v As Variant
    Dim found As Boolean

    v = ReadStageVariable("OUT", varName, found)

    If Not found Then
        v = SafeNameValue(varName)
    End If

    If IsError(v) Then GoTo Unavailable
    If IsEmpty(v) Or IsNull(v) Then GoTo Unavailable

    If IsNumeric(v) Then
        FormatProofValue = _
            Format$(CDbl(v), "0.0") & " " & unit
        Exit Function
    End If

Unavailable:
    FormatProofValue = "– " & unit
End Function


Private Function ProofStatusLabel( _
    ByVal title As String, _
    ByVal flagName As String, _
    ByVal requiresMobility As Boolean) As String

    Dim mobilityValue As Variant
    Dim flagValue As Variant
    Dim mobilityFound As Boolean
    Dim flagFound As Boolean
    Dim mobility As Boolean
    Dim achieved As Boolean

    mobilityValue = ReadStageVariable( _
        "IN", "mobility_is_included", mobilityFound)

    If Not mobilityFound Then
        ProofStatusLabel = title & " ?"
        Exit Function
    End If

    If Not TryReadBoolean(mobilityValue, mobility) Then
        ProofStatusLabel = title & " ?"
        Exit Function
    End If

    If mobility <> requiresMobility Then
        ProofStatusLabel = title & " n. a."
        Exit Function
    End If

    flagValue = ReadStageVariable("OUT", flagName, flagFound)

    If Not flagFound Then
        ProofStatusLabel = title & " ?"
        Exit Function
    End If

    If Not TryReadBoolean(flagValue, achieved) Then
        ProofStatusLabel = title & " ?"
        Exit Function
    End If

    If achieved Then
        ProofStatusLabel = title & " " & ChrW(&H2713)
    Else
        ProofStatusLabel = title & " " & ChrW(&H2717)
    End If
End Function


' Liest eine Variable anhand von IN/OUT[var_name]
' und gibt den aktuellen Wert aus IN[STAGE] bzw. OUT[Live] zurück.

Private Function ReadStageVariable( _
    ByVal tableName As String, _
    ByVal varName As String, _
    ByRef found As Boolean) As Variant

    Dim tbl As ListObject
    Dim namesCol As Range
    Dim valueCol As Range
    Dim i As Long

    found = False

    On Error GoTo Missing

    Set tbl = getTable(tableName)
    Set namesCol = tbl.ListColumns("var_name").DataBodyRange
    Select Case UCase$(tableName)
        Case "IN"
            Set valueCol = tbl.ListColumns("STAGE").DataBodyRange
        Case "OUT"
            Set valueCol = tbl.ListColumns("Live").DataBodyRange
        Case Else
            Exit Function
    End Select

    For i = 1 To namesCol.Rows.count

        If StrComp(CStr(namesCol.Cells(i, 1).Value2), _
                   varName, vbBinaryCompare) = 0 Then

            ReadStageVariable = valueCol.Cells(i, 1).Value2
            found = True
            Exit Function
        End If

    Next i

Missing:
End Function


Private Function TryReadBoolean( _
    ByVal v As Variant, _
    ByRef result As Boolean) As Boolean

    If IsError(v) Then Exit Function
    If IsEmpty(v) Or IsNull(v) Then Exit Function

    Select Case LCase$(Trim$(CStr(v)))

        Case "true", "wahr", "1", "-1", "yes", "ja"
            result = True
            TryReadBoolean = True

        Case "false", "falsch", "0", "no", "nein"
            result = False
            TryReadBoolean = True

    End Select
End Function


' ============================================================
' NACHWEIS NAVIGATION
' ============================================================

Public Sub OnProofAction(control As IRibbonControl)
    Dim target As String
    Dim flagName As String

    On Error GoTo EH

    Select Case LCase$(CStr(control.Tag))

        Case "pei"
            target = "C131"

        Case "gwp"
            target = "C157"

        Case "peq"
            flagName = "declaration_achieved_ped"

        Case "peqm"
            flagName = "declaration_achieved_pedm"

        Case "knpeq"
            flagName = "declaratio_achieved_cnped"

        Case "audit"
            ShowAuditSheet
            Exit Sub

        Case Else
            Exit Sub
    End Select

    If Len(target) > 0 Then
        Application.GoTo o_Results.Range(target), True
    Else
        o_Declaration.Activate
    End If

    Exit Sub

EH:
    MsgBox "Nachweis konnte nicht geöffnet werden:" & _
        vbCrLf & Err.Description, vbExclamation
End Sub


Private Sub GoToOutVariable(ByVal varName As String)
    Dim tbl As ListObject
    Dim col As Range
    Dim i As Long

    Set tbl = getTable("OUT")
    Set col = tbl.ListColumns("var_name").DataBodyRange

    For i = 1 To col.Rows.count
        If StrComp(CStr(col.Cells(i, 1).Value2), _
                   varName, vbBinaryCompare) = 0 Then

            Application.GoTo col.Cells(i, 1), True
            Exit Sub
        End If
    Next i

    Err.Raise vbObjectError + 33121, _
        "GoToOutVariable", _
        "OUT-Variable nicht gefunden: " & varName
End Sub


Private Sub ShowAuditSheet()
    NavigateTo "page_anchor_audit"
End Sub


' ============================================================
' 6. PRESET MENU CALLBACKS
'
' Die Namen entsprechen weiterhin der bestehenden XML.
' Intern wird nur noch ein gemeinsamer Builder verwendet.
' ============================================================

Public Sub GetMenu_Geometry(c As IRibbonControl, ByRef v)
    BuildPresetMenu "geometry", v
End Sub

Public Sub GetMenu_Renovation(c As IRibbonControl, ByRef v)
    BuildPresetMenu "renovation", v
End Sub

Public Sub GetMenu_WeatherDataset(c As IRibbonControl, ByRef v)
    BuildPresetMenu "weather", v
End Sub

Public Sub GetMenu_HullQuality(c As IRibbonControl, ByRef v)
    BuildPresetMenu "hulls", v
End Sub

Public Sub GetMenu_AirTightness(c As IRibbonControl, ByRef v)
    BuildPresetMenu "airtightness", v
End Sub

Public Sub GetMenu_ShadingGeometry(c As IRibbonControl, ByRef v)
    BuildPresetMenu "shading", v
End Sub

Public Sub GetMenu_MobileShading(c As IRibbonControl, ByRef v)
    BuildPresetMenu "mobile", v
End Sub

Public Sub GetMenu_BuildingMass(c As IRibbonControl, ByRef v)
    BuildPresetMenu "mass", v
End Sub

Public Sub GetMenu_HeatingSystem(c As IRibbonControl, ByRef v)
    BuildPresetMenu "heating", v
End Sub

Public Sub GetMenu_EmissionSystem(c As IRibbonControl, ByRef v)
    BuildPresetMenu "emission", v
End Sub

Public Sub GetMenu_CooledUsages(c As IRibbonControl, ByRef v)
    BuildPresetMenu "cooled", v
End Sub

Public Sub GetMenu_CoolingSystem(c As IRibbonControl, ByRef v)
    BuildPresetMenu "cooling", v
End Sub

Public Sub GetMenu_DHW(c As IRibbonControl, ByRef v)
    BuildPresetMenu "dhw", v
End Sub

Public Sub GetMenu_DistrictVentilation(c As IRibbonControl, ByRef v)
    BuildPresetMenu "ventmodes", v
End Sub

Public Sub GetMenu_MechanicalVentilation(c As IRibbonControl, ByRef v)
    BuildPresetMenu "ventmechanical", v
End Sub

Public Sub GetMenu_WindowVentilation(c As IRibbonControl, ByRef v)
    BuildPresetMenu "ventwindow", v
End Sub

Public Sub GetMenu_LocalRenewables(c As IRibbonControl, ByRef v)
    BuildPresetMenu "localrenewables", v
End Sub

Public Sub GetMenu_PVProfiles(c As IRibbonControl, ByRef v)
    BuildPresetMenu "pvprofiles", v
End Sub

Public Sub GetMenu_FlexibilityType(c As IRibbonControl, ByRef v)
    BuildPresetMenu "flex", v
End Sub

Public Sub GetMenu_ThermalMassFlex(c As IRibbonControl, ByRef v)
    BuildPresetMenu "thermal", v
End Sub

Public Sub GetMenu_BatteryStorage(c As IRibbonControl, ByRef v)
    BuildPresetMenu "battery", v
End Sub

Public Sub GetMenu_DHWBufferFlex(c As IRibbonControl, ByRef v)
    BuildPresetMenu "dhwbuffer", v
End Sub

Public Sub GetMenu_MobilityRegion(c As IRibbonControl, ByRef v)
    BuildPresetMenu "mobility", v
End Sub

Public Sub GetMenu_BidirectionalCharging(c As IRibbonControl, ByRef v)
    BuildPresetMenu "bidi", v
End Sub

Public Sub GetMenu_GHGBuildingMass(c As IRibbonControl, ByRef v)
    BuildPresetMenu "ghgmass", v
End Sub

Public Sub GetMenu_UsageParameters(c As IRibbonControl, ByRef v)
    BuildPresetMenu "usage", v
End Sub


' ============================================================
' 7. PRESET CONFIGURATION
'
' mode:
'   table   -> ApplyTabularPreset
'   weather -> ApplyPresetFromSource
'   direct  -> Zellwert schreiben
'   toggle  -> 0/1 schreiben
' ============================================================

Private Sub PresetConfig( _
    ByVal key As String, _
    ByRef rangeName As String, _
    ByRef tableName As String, _
    ByRef mode As String, _
    ByRef preferStart As Boolean)

    rangeName = vbNullString
    tableName = vbNullString
    mode = "table"
    preferStart = True

    Select Case key

        Case "geometry"
            rangeName = "start_selection_geometry"
            tableName = "Presets_geometry_table"

        Case "renovation"
            rangeName = "start_selection_renovation"
            tableName = "Presets_renovation_table"

        Case "weather"
            rangeName = "start_selection_weather"
            mode = "weather"

        Case "hulls"
            rangeName = "start_selection_hulls"
            tableName = "Presets_hulls_table"

        Case "airtightness"
            rangeName = "start_selection_air_tightness"
            tableName = "Presets_air_tightness_table"

        Case "shading"
            rangeName = "start_selection_shading_geometry"
            tableName = "Presets_shading_geometry_table"

        Case "mobile"
            rangeName = "start_selection_mobile_shading"
            tableName = "Presets_mobile_shading_table"

        Case "mass"
            rangeName = "start_selection_building_mass"
            tableName = "Presets_building_mass_table"

        Case "heating"
            rangeName = "start_selection_heating_system"
            tableName = "Presets_heating_system_table"

        Case "emission"
            rangeName = "start_selection_heating_emission_system"
            tableName = "Presets_emission_system_table"

        Case "cooled"
            rangeName = "start_selection_cooling_modes"
            tableName = "Presets_cooling_modes_table"

        Case "cooling"
            rangeName = "start_selection_cooling_system"
            tableName = "Presets_cooling_system_table"

        Case "dhw"
            rangeName = "start_selection_dhw_system"
            tableName = "Presets_dhw_system_table"

        Case "ventmodes"
            rangeName = "start_selection_vent_modes"
            tableName = "Presets_vent_modes_table"

        Case "ventmechanical"
            rangeName = "start_selection_ventilation_system"
            tableName = "Presets_ventilation_system_table"

        Case "ventwindow"
            rangeName = "start_selection_vent_night_modes"
            tableName = "Presets_vent_night_modes_table"

        Case "localrenewables"
            rangeName = "PV_is_used"
            mode = "toggle"
            preferStart = False

        Case "pvprofiles"
            rangeName = "PV_profile_name"
            mode = "direct"
            preferStart = False

        Case "flex"
            rangeName = "start_selection_flexibility_system"
            tableName = "Presets_flexibility_system_table"

        Case "thermal"
            rangeName = "start_selection_flexibility_thermal"
            tableName = "Presets_flexibility_thermal_table"

        Case "battery"
            rangeName = "start_selection_battery_system"
            tableName = "Presets_battery_system_table"

        Case "dhwbuffer"
            rangeName = "flex_dhw_use"
            mode = "toggle"
            preferStart = False

        Case "mobility"
            rangeName = "start_selection_mobility"
            tableName = "Presets_mobility_table"

        Case "bidi"
            rangeName = "ev_bidirectional_use"
            mode = "toggle"
            preferStart = False

        Case "ghgmass"
            rangeName = "start_selection_construction_type"
            tableName = "Presets_construction_type_table"

        Case "usage"
            rangeName = "start_selection_usage_parameters"
            mode = "direct"
            preferStart = False

        Case Else
            Err.Raise vbObjectError + 5201, _
                "PresetConfig", "Unbekanntes Preset: " & key

    End Select
End Sub


' ============================================================
' 8. GENERIC PRESET MENU BUILDER
' ============================================================

Private Sub BuildPresetMenu( _
    ByVal key As String, _
    ByRef content)

    Dim rangeName As String
    Dim tableName As String
    Dim mode As String
    Dim preferStart As Boolean

    Dim validationCell As Range
    Dim values As Collection
    Dim xml As String
    Dim labelText As String
    Dim i As Long
    Dim n As Long

    On Error GoTo EH

    PresetConfig key, rangeName, tableName, _
                 mode, preferStart

    xml = "<menu xmlns='" & MENU_NS & "'>"

    ' Toggles haben immer genau zwei Einträge.
    If mode = "toggle" Then

        xml = xml & _
            "<button id='p_" & key & "_1' " & _
            "label='Ein' tag='1' " & _
            "onAction='OnRibbonPresetChoice'/>"

        xml = xml & _
            "<button id='p_" & key & "_2' " & _
            "label='Aus' tag='0' " & _
            "onAction='OnRibbonPresetChoice'/>"

    Else

        Set validationCell = _
            GetNamedRangeFlexible(rangeName, preferStart)

        If validationCell Is Nothing Then
            content = DisabledMenu(key, "Auswahlzelle fehlt")
            Exit Sub
        End If

        Set values = GetValidationValues(validationCell)

        If values Is Nothing Then
            content = DisabledMenu(key, "Keine Auswahlliste")
            Exit Sub
        End If

        n = 0

        For i = 1 To values.count

            labelText = Trim$(CStr(values(i)))

            If Len(labelText) > 0 And _
               LCase$(labelText) <> "auswählen" And _
               LCase$(labelText) <> "- auswählen -" And _
               LCase$(labelText) <> "-- auswählen --" And _
               LCase$(labelText) <> "(auswählen)" Then

                n = n + 1

                xml = xml & _
                    "<button id='p_" & key & "_" & n & "' " & _
                    "label='" & XmlAttr(labelText) & "' " & _
                    "tag='" & XmlAttr(labelText) & "' " & _
                    "onAction='OnRibbonPresetChoice'/>"

            End If

        Next i

        If n = 0 Then
            content = DisabledMenu(key, "Keine Einträge")
            Exit Sub
        End If

    End If

    content = xml & "</menu>"
    Exit Sub

EH:
    content = DisabledMenu(key, "Preset nicht verfügbar")
    Log_Warn "Ribbon Preset", key & ": " & Err.Description
End Sub


' ============================================================
' 9. GENERIC PRESET ACTION
'
' Die Button-ID enthält die Preset-Kategorie:
' p_geometry_1, p_heating_2 usw.
'
' Der Tag enthält ausschließlich den ausgewählten Wert.
' ============================================================

Public Sub OnRibbonPresetChoice(control As IRibbonControl)

    Dim parts() As String
    Dim key As String
    Dim selectedValue As String

    Dim rangeName As String
    Dim tableName As String
    Dim mode As String
    Dim preferStart As Boolean

    Dim targetCell As Range

    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope
    Dim errText As String

    On Error GoTo EH

    parts = Split(CStr(control.ID), "_")

    If UBound(parts) <> 2 Then
        Err.Raise vbObjectError + 5202, , _
            "Ungültige Preset-Button-ID: " & control.ID
    End If

    If parts(0) <> "p" Then
        Err.Raise vbObjectError + 5203, , _
            "Ungültige Preset-Button-ID: " & control.ID
    End If

    key = parts(1)
    selectedValue = CStr(control.Tag)

    PresetConfig key, rangeName, tableName, _
                 mode, preferStart

    ' Wetterauswahl wie in der bisherigen Implementierung.
    If mode = "weather" Then
        ApplyPresetFromSource "from List", selectedValue
        RefreshRibbon
        Exit Sub
    End If

    Set appGuard = b_AppState.BeginFastMode("RibbonPreset")
    Set logScope = Log_Begin("RibbonPreset: " & key)

    Set targetCell = _
        GetNamedRangeFlexible(rangeName, preferStart)

    If targetCell Is Nothing Then
        Err.Raise vbObjectError + 5204, , _
            "Zielzelle fehlt: " & rangeName
    End If

    Select Case mode

        Case "table"
            targetCell.value = selectedValue

            ApplyTabularPreset _
                tableName, selectedValue, True

        Case "direct"
            targetCell.value = selectedValue

        Case "toggle"
            Select Case selectedValue
                Case "1"
                    targetCell.value = 1
                Case "0"
                    targetCell.value = 0
                Case Else
                    Err.Raise vbObjectError + 5205, , _
                        "Ungültiger Toggle-Wert: " & selectedValue
            End Select

        Case Else
            Err.Raise vbObjectError + 5206, , _
                "Unbekannter Preset-Modus: " & mode

    End Select

    Log_Info "Ribbon Preset", _
        rangeName & " = " & selectedValue

    Set logScope = Nothing
    Set appGuard = Nothing

    RefreshRibbon
    Exit Sub

EH:
    errText = Err.Description

    On Error Resume Next
    Log_Warn "Ribbon Preset", key & ": " & errText

    Set logScope = Nothing
    Set appGuard = Nothing
    On Error GoTo 0

    MsgBox "Preset konnte nicht angewendet werden:" & _
        vbCrLf & errText, vbExclamation
End Sub


' ============================================================
' 10. VALIDATION / NAMED RANGE HELPERS
' ============================================================

Private Function GetNamedRangeFlexible( _
    ByVal rangeName As String, _
    Optional ByVal preferStart As Boolean = True) As Range

    On Error Resume Next

    If preferStart Then
        Set GetNamedRangeFlexible = _
            i0_Start.names(rangeName).RefersToRange
    End If

    If GetNamedRangeFlexible Is Nothing Then
        Set GetNamedRangeFlexible = _
            ThisWorkbook.names(rangeName).RefersToRange
    End If

    If GetNamedRangeFlexible Is Nothing Then
        Set GetNamedRangeFlexible = _
            i0_Start.names(rangeName).RefersToRange
    End If

    If GetNamedRangeFlexible Is Nothing Then
        Set GetNamedRangeFlexible = _
            i0_Start.Range(rangeName)
    End If

    On Error GoTo 0
End Function

Private Function GetValidationValues( _
    ByVal validationCell As Range) As Collection

    Dim f As String
    Dim rawList As String
    Dim values As New Collection
    Dim rng As Range
    Dim v As Variant

    On Error Resume Next
    f = validationCell.Validation.Formula1
    On Error GoTo 0

    If Len(Trim$(f)) = 0 Then
        Set GetValidationValues = values
        Exit Function
    End If

    If Left$(f, 1) <> "=" Then
        AddCsvValues values, f
        Set GetValidationValues = values
        Exit Function
    End If

    f = Mid$(f, 2)

    Set rng = ResolveRangeExpression( _
        validationCell.Parent, f)

    If Not rng Is Nothing Then
        AddRangeValues values, rng
    Else
        v = Empty

        On Error Resume Next
        v = validationCell.Parent.Evaluate(f)
        On Error GoTo 0

        AddVariantValues values, v
    End If

    Set GetValidationValues = values
End Function

Private Function ResolveRangeExpression( _
    ByVal ws As Worksheet, _
    ByVal expression As String) As Range

    Dim expr As String
    expr = Trim$(expression)

    On Error Resume Next

    Set ResolveRangeExpression = ws.Range(expr)

    If ResolveRangeExpression Is Nothing Then
        Set ResolveRangeExpression = _
            ws.Range(Replace(expr, "#", ""))
    End If

    If ResolveRangeExpression Is Nothing Then
        Set ResolveRangeExpression = _
            ws.Parent.names(expr).RefersToRange
    End If

    If ResolveRangeExpression Is Nothing Then
        Set ResolveRangeExpression = _
            ws.Parent.names(Replace(expr, "#", "")).RefersToRange
    End If

    If ResolveRangeExpression Is Nothing Then
        Set ResolveRangeExpression = _
            ws.names(expr).RefersToRange
    End If

    On Error GoTo 0
End Function

Private Sub AddRangeValues( _
    ByRef values As Collection, _
    ByVal rng As Range)

    Dim cell As Range

    For Each cell In rng.Cells
        If Not IsError(cell.value) Then
            If Len(Trim$(CStr(cell.value))) > 0 Then
                values.Add CStr(cell.value)
            End If
        End If
    Next cell
End Sub

Private Sub AddVariantValues( _
    ByRef values As Collection, _
    ByVal v As Variant)

    Dim r As Long
    Dim c As Long

    If IsEmpty(v) Then Exit Sub
    If IsError(v) Then Exit Sub

    If IsArray(v) Then

        On Error GoTo OneDimensional

        For r = LBound(v, 1) To UBound(v, 1)
            For c = LBound(v, 2) To UBound(v, 2)
                If Not IsError(v(r, c)) Then
                    If Len(Trim$(CStr(v(r, c)))) > 0 Then
                        values.Add CStr(v(r, c))
                    End If
                End If
            Next c
        Next r
        Exit Sub

OneDimensional:
        Err.Clear
        On Error GoTo 0

        For r = LBound(v) To UBound(v)
            If Not IsError(v(r)) Then
                If Len(Trim$(CStr(v(r)))) > 0 Then
                    values.Add CStr(v(r))
                End If
            End If
        Next r

    Else
        If Len(Trim$(CStr(v))) > 0 Then
            values.Add CStr(v)
        End If
    End If
End Sub

Private Sub AddCsvValues( _
    ByRef values As Collection, _
    ByVal csvText As String)

    Dim parts() As String
    Dim i As Long
    Dim separator As String

    separator = Application.International(xlListSeparator)

    If InStr(csvText, separator) > 0 Then
        parts = Split(csvText, separator)
    Else
        parts = Split(csvText, ",")
    End If

    For i = LBound(parts) To UBound(parts)
        If Len(Trim$(parts(i))) > 0 Then
            values.Add Trim$(parts(i))
        End If
    Next i
End Sub



Private Function ExpertSheetNames( _
    ByVal groupName As String) As Variant

    Select Case LCase$(groupName)

        Case "developer"
            ExpertSheetNames = Array( _
                "IN", "Settings", "Ranges", "OUT", "SIM2")

        Case "batch"
            ExpertSheetNames = Array("SCEN")

        Case "log"
            ExpertSheetNames = Array("Log")

        Case "lca"
            ExpertSheetNames = Array("LCA_Bauweisen", "LCA_Komponenten")

        Case Else
            Err.Raise vbObjectError + 34001, , _
                "Unbekannte Blattgruppe: " & groupName
    End Select
End Function


Public Sub GetExpertSheetPressed( _
    control As IRibbonControl, _
    ByRef pressed)

    Dim sheetNames As Variant
    Dim name As Variant

    On Error GoTo Failed

    sheetNames = ExpertSheetNames(control.Tag)
    pressed = True

    For Each name In sheetNames
        If ThisWorkbook.Worksheets(CStr(name)).Visible _
            <> xlSheetVisible Then

            pressed = False
            Exit Sub
        End If
    Next name

    Exit Sub

Failed:
    pressed = False
End Sub


Public Sub OnExpertSheetToggle( _
    control As IRibbonControl, _
    pressed As Boolean)

    Dim sheetNames As Variant
    Dim name As Variant
    Dim ws As Worksheet
    Dim visibleOutsideGroup As Boolean

    On Error GoTo EH

    If ThisWorkbook.ProtectStructure Then
        Err.Raise vbObjectError + 34002, , _
            "Die Arbeitsmappenstruktur ist geschützt."
    End If

    sheetNames = ExpertSheetNames(control.Tag)

    ' Zuerst prüfen, ob alle Zielblätter existieren.
    For Each name In sheetNames
        Set ws = ThisWorkbook.Worksheets(CStr(name))
    Next name

    ' Excel benötigt mindestens ein sichtbares Blatt.
    If Not pressed Then
        For Each ws In ThisWorkbook.Worksheets
            If ws.Visible = xlSheetVisible Then
                If Not IsExpertGroupSheet(ws.name, sheetNames) Then
                    visibleOutsideGroup = True
                    Exit For
                End If
            End If
        Next ws

        If Not visibleOutsideGroup Then
            Err.Raise vbObjectError + 34003, , _
                "Mindestens ein anderes Blatt muss sichtbar bleiben."
        End If
    End If

    For Each name In sheetNames
        SetSheetVisibility CStr(name), pressed
    Next name
    
    ' Beim Einblenden direkt zum ersten Blatt der Gruppe wechseln
    If pressed Then
        ThisWorkbook.Worksheets(CStr(sheetNames(LBound(sheetNames)))).Activate
    End If

CleanExit:
    RefreshRibbon
    Exit Sub

EH:
    MsgBox "Blattsichtbarkeit konnte nicht geändert werden:" _
        & vbCrLf & Err.Description, vbExclamation
    Resume CleanExit
End Sub


Private Function IsExpertGroupSheet( _
    ByVal sheetName As String, _
    ByVal sheetNames As Variant) As Boolean

    Dim name As Variant

    For Each name In sheetNames
        If StrComp(sheetName, CStr(name), vbTextCompare) = 0 Then
            IsExpertGroupSheet = True
            Exit Function
        End If
    Next name
End Function




' ============================================================
' 11. XML HELPERS
' ============================================================

Private Function XmlAttr(ByVal value As String) As String
    value = Replace(value, "&", "&amp;")
    value = Replace(value, "<", "&lt;")
    value = Replace(value, ">", "&gt;")
    value = Replace(value, "'", "&apos;")
    value = Replace(value, """", "&quot;")

    XmlAttr = value
End Function

Private Function DisabledMenu( _
    ByVal key As String, _
    ByVal labelText As String) As String

    DisabledMenu = _
        "<menu xmlns='" & MENU_NS & "'>" & _
        "<button id='disabled_" & XmlAttr(key) & "' " & _
        "label='" & XmlAttr(labelText) & "' " & _
        "enabled='false'/>" & _
        "</menu>"
End Function


Public Sub OnExpertAction(control As IRibbonControl)

    Select Case control.Tag

        Case "trace_error"
            Call CallJumpToPrecedentError
            
        Case "check_model"
            ' Modellprüfung auf Basis der OUT-Testindikatoren
            Call Deploy_RunTests

    End Select

End Sub



