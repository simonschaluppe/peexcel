
Option Explicit

' Laufzeitannahmen in Sekunden
Private Const SEC_LOAD As Long = 15
Private Const SEC_SIM As Long = 15
Private Const SEC_SAVE As Long = 3
Private Const SEC_EXPORT As Long = 20

Public Sub RunScenarios()
    Call ScenarioBatch(False)
End Sub

Public Sub CheckScenarioBatch()
    Call ScenarioBatch(True)
End Sub

Public Function RunScenariosAutomated( _
    ByVal reloadBase As Boolean _
) As Boolean

    RunScenariosAutomated = ScenarioBatch( _
        dryRun:=False, _
        automated:=True, _
        reloadBase:=reloadBase)

End Function

Private Function ScenarioBatch( _
    ByVal dryRun As Boolean, _
    Optional ByVal automated As Boolean = False, _
    Optional ByVal reloadBase As Variant _
) As Boolean
    Dim lo As ListObject, loIN As ListObject, pt As ListObject
    Dim lr As ListRow, pr As ListRow
    Dim marker As ListColumn, presetCol As ListColumn, varCol As ListColumn, baseCol As ListColumn
    Dim cell As Range, firstBad As Range
    Dim names As Object, Missing As Object
    Dim idxName As Long, idxSim As Long, idxBase As Long, idxSkip As Long
    Dim idxTime As Long, idxSave As Long, idxExport As Long
    Dim i As Long, c As Long, ix As Variant, done As Long
    Dim n As Long, nLoad As Long, nSkip As Long, nExport As Long
    Dim nBad As Long, nErrors As Long, seconds As Long
    Dim scenName As String, baseName As String, lastBase As String
    Dim presetName As String, presetSource As String, resolved As String
    Dim issues As String, badText As String, preview As String, msg As String, errText As String
    Dim found As Boolean, mustLoad As Boolean, presetOK As Boolean, flagsOK As Boolean
    Dim appGuard As CAppStateGuard, logScope As CLogScope
    Dim targetPath As String

    On Error GoTo ErrHandler

    
    Set lo = getTable("Scenarios")
    Set loIN = getTable("IN")
    Set names = CreateObject("Scripting.Dictionary")
    Set Missing = CreateObject("Scripting.Dictionary")
    names.CompareMode = vbTextCompare

    idxName = lo.ListColumns("Scenario Name").Index
    idxSim = lo.ListColumns("Simulieren?").Index
    idxBase = lo.ListColumns("Base Scenario").Index
    idxSkip = lo.ListColumns("Skip base reload?").Index
    idxTime = lo.ListColumns("Zeitpunkt").Index
    idxSave = lo.ListColumns("SAVE as Scenario in Inputs?").Index
    idxExport = lo.ListColumns("Export as single project file incl. Timeseries?").Index

    ' --- Precheck ---
    For Each lr In lo.ListRows
        If IsError(lr.Range(1, idxSim).value) Then
            nErrors = nErrors + 1
            issues = issues & vbCrLf & "Zeile " & lr.Range.Row & ": Simulieren? enthält Excel-Fehler"
        ElseIf IsTrueish(lr.Range(1, idxSim).value) Then
            n = n + 1
            scenName = ""
            baseName = ""
            If Not IsError(lr.Range(1, idxName).value) Then scenName = Trim$(CStr(lr.Range(1, idxName).value))
            If Not IsError(lr.Range(1, idxBase).value) Then baseName = Trim$(CStr(lr.Range(1, idxBase).value))

            If Len(scenName) = 0 Then
                nErrors = nErrors + 1
                issues = issues & vbCrLf & "Zeile " & lr.Range.Row & ": Scenario Name fehlt"
                lr.Range(1, idxName).Interior.color = RGB(255, 199, 206)
            ElseIf names.Exists(scenName) Then
                nErrors = nErrors + 1
                issues = issues & vbCrLf & "Zeile " & lr.Range.Row & ": Doppelter Name: " & scenName
                lr.Range(1, idxName).Interior.color = RGB(255, 199, 206)
            Else
                names.Add scenName, True
            End If

            Set baseCol = Nothing
            On Error Resume Next
            If Len(baseName) > 0 Then Set baseCol = loIN.ListColumns(baseName)
            On Error GoTo ErrHandler
            If baseCol Is Nothing Then
                nErrors = nErrors + 1
                issues = issues & vbCrLf & "Zeile " & lr.Range.Row & ": Basis nicht in IN: " & baseName
                lr.Range(1, idxBase).Interior.color = RGB(255, 199, 206)
            End If

            ' Steuerflags prüfen (leer = FALSCH)
            flagsOK = True
            For Each ix In Array(idxSkip, idxSave, idxExport)
                Set cell = lr.Range(1, CLng(ix))
                If IsError(cell.value) Then
                    flagsOK = False
                Else
                    Select Case UCase$(Trim$(CStr(cell.value)))
                        Case "", "WAHR", "FALSCH", "TRUE", "FALSE", "1", "0"
                        Case Else: flagsOK = False
                    End Select
                End If
                If Not flagsOK Then
                    nErrors = nErrors + 1
                    issues = issues & vbCrLf & "Zeile " & lr.Range.Row & ": Ungültiger Steuerwert: " & lo.ListColumns(CLng(ix)).name
                    cell.Interior.color = RGB(255, 199, 206)
                    flagsOK = True
                End If
            Next ix

            If automated And Not IsMissing(reloadBase) Then
                mustLoad = CBool(reloadBase)
            Else
                mustLoad = (done = 0 Or _
                            Not IsTrueish(lr.Range(1, idxSkip).value) Or _
                            StrComp(baseName, lastBase, vbTextCompare) <> 0)
            End If
                        
            If mustLoad Then nLoad = nLoad + 1 Else nSkip = nSkip + 1
            If IsTrueish(lr.Range(1, idxExport).value) Then nExport = nExport + 1
            If n <= 8 Then preview = preview & vbCrLf & n & ". " & scenName & _
                IIf(mustLoad, " [Basis laden]", " [Basis beibehalten]")
            lastBase = baseName

            ' Presets rechts von "Skip base reload?" prüfen
            For c = idxSkip + 1 To lo.ListColumns.count
                Set cell = lr.Range(1, c)
                presetName = ""
                If IsError(cell.value) Then
                    presetName = "#Excel-Fehler"
                Else
                    presetName = Trim$(CStr(cell.value))
                End If
                If Len(presetName) = 0 Then GoTo NextPreset

                presetSource = lo.ListColumns(c).name
                found = False
                resolved = ""
                Set pt = Nothing
                Set marker = Nothing
                Set varCol = Nothing
                Set presetCol = Nothing

                If PresetTableExists(presetSource) Then
                    Set pt = getTable(presetSource)
                    If pt.ListRows.count > 0 Then
                        On Error Resume Next
                        Set marker = pt.ListColumns("PRESETS>")
                        Set varCol = pt.ListColumns("var_name")
                        On Error GoTo ErrHandler

                        If Not marker Is Nothing And Not varCol Is Nothing Then
                            If Not IsError(Application.Match("dropdown_name", varCol.DataBodyRange, 0)) Then
                                resolved = PresetColNameByDropdownName(pt, marker, presetName)
                                If Len(resolved) > 0 Then
                                    On Error Resume Next
                                    Set presetCol = pt.ListColumns(resolved)
                                    On Error GoTo ErrHandler
                                    If Not presetCol Is Nothing Then found = (presetCol.Index > marker.Index)
                                End If
                            End If
                        End If
                    End If
                Else
                    Set pt = getTable("presets")
                    i = pt.ListColumns("Preset Name").Index
                    For Each pr In pt.ListRows
                        If StrComp(Trim$(CStr(pr.Range(1, i).value)), presetName, vbBinaryCompare) = 0 Then
                            found = True
                            Exit For
                        End If
                    Next pr
                End If

                If found Then
                    cell.Interior.color = RGB(198, 239, 206) ' Grün
                Else
                    nBad = nBad + 1
                    cell.Interior.color = RGB(255, 199, 206)
                    Missing(cell.Address(External:=True)) = True
                    If firstBad Is Nothing Then Set firstBad = cell
                    If nBad <= 10 Then badText = badText & vbCrLf & _
                        cell.Address(False, False) & " (" & scenName & "): " & presetName
                End If
NextPreset:
            Next c
        End If
    Next lr

    If nErrors > 0 Then
        If automated Then
            Err.Raise vbObjectError + 2203, "ScenarioBatch", _
                "Precheck fehlgeschlagen: " & Left$(issues, 3000)
        End If
    
        MsgBox "Precheck fehlgeschlagen (" & nErrors & " Fehler):" & _
               vbCrLf & Left$(issues, 3000), vbCritical
        Exit Function
    End If
    If n = 0 Then
        If automated Then
            Err.Raise vbObjectError + 2204, "ScenarioBatch", _
                "Keine Szenarien ausgewählt."
        End If
    
        MsgBox "Keine Szenarien ausgewählt.", vbInformation
        Exit Function
    End If

    ' Fehlende Presets: ignorieren oder abbrechen
    If nBad > 0 Then
        If automated Then
            Err.Raise vbObjectError + 2205, "ScenarioBatch", _
                nBad & " Preset(s) nicht gefunden:" & badText
        End If
    
        firstBad.Worksheet.Activate
        firstBad.Select
    
        msg = nBad & " Preset(s) nicht gefunden:" & vbCrLf & badText
        If nBad > 10 Then msg = msg & vbCrLf & "... weitere fehlen."
    
        msg = msg & vbCrLf & vbCrLf & _
            "JA = Fehlende Presets ignorieren" & vbCrLf & _
            "NEIN = Batch abbrechen"
    
        If MsgBox(msg, vbYesNo + vbExclamation + vbDefaultButton2, _
                  "PEExcel – Presets fehlen") <> vbYes Then Exit Function
    End If

    ' Vorschau und Laufzeit
    seconds = nLoad * SEC_LOAD + n * (SEC_SIM + SEC_SAVE) + nExport * SEC_EXPORT
    msg = "Szenarien: " & n & vbCrLf & _
          "Basis laden: " & nLoad & vbCrLf & _
          "Basis beibehalten: " & nSkip & vbCrLf & _
          "Zeitreihenexporte: " & nExport & vbCrLf & _
          "Ignorierte Presets: " & nBad & vbCrLf & vbCrLf & _
          "Geschätzte Dauer: " & (seconds \ 60) & ":" & _
          Format$(seconds Mod 60, "00") & " min" & vbCrLf & _
          "(Laden " & SEC_LOAD & "s, Sim " & SEC_SIM & "s, Speichern " & _
          SEC_SAVE & "s, Export " & SEC_EXPORT & "s)" & _
          vbCrLf & vbCrLf & "Reihenfolge:" & preview
    If n > 8 Then msg = msg & vbCrLf & "... und " & (n - 8) & " weitere."

    If dryRun Then
        MsgBox msg, vbInformation, "PEExcel – Precheck"
        ScenarioBatch = True
        Exit Function
    End If
    
    If Not automated Then
        If MsgBox(msg & vbCrLf & vbCrLf & "Simulation starten?", _
                  vbYesNo + vbQuestion + vbDefaultButton2, _
                  "PEExcel – Batch starten") <> vbYes Then Exit Function
    End If
    ' --- Batch ausführen ---
    Set appGuard = b_AppState.BeginFastMode("RunScenarios")
    Set logScope = Log_Begin("RunScenarios")
    lastBase = ""
    
    ' Rebuild destinations once for this batch.
    ClearStageTargetCache

    For Each lr In lo.ListRows
        If IsTrueish(lr.Range(1, idxSim).value) Then
            scenName = Trim$(CStr(lr.Range(1, idxName).value))
            baseName = Trim$(CStr(lr.Range(1, idxBase).value))
            
            If automated And Not IsMissing(reloadBase) Then
                mustLoad = CBool(reloadBase)
            Else
                mustLoad = (done = 0 Or _
                            Not IsTrueish(lr.Range(1, idxSkip).value) Or _
                            StrComp(baseName, lastBase, vbTextCompare) <> 0)
            End If

            If mustLoad Then
                Application.StatusBar = ProgMsg(done + 1, n, scenName, "Basis laden")
                Log_Info "Basis laden:", baseName
                load_IN_Column baseName, save_output:=False, overwriteMode:="yes_all", reuseCache:=True
            Else
                Log_Info "Basis beibehalten:", baseName
            End If
            lastBase = baseName

            ' Presets anwenden und Erfolg kontrollieren
            Log_Info "Presets laden:", scenName
            For c = idxSkip + 1 To lo.ListColumns.count
                Set cell = lr.Range(1, c)
                If Missing.Exists(cell.Address(External:=True)) Then
                    Log_Warn "Preset ignoriert:", lo.ListColumns(c).name & " / " & CStr(cell.text)
                ElseIf Len(Trim$(CStr(cell.value))) > 0 Then
                    presetOK = False
                    ApplyPresetFromSource _
                        preset_source:=lo.ListColumns(c).name, _
                        preset_name:=CStr(cell.value), _
                        name_is_dropdown_name:=True, _
                        silent:=True, _
                        success:=presetOK

                    If Not presetOK Then
                        Err.Raise vbObjectError + 2103, "RunScenarios", _
                            "Preset nicht vollständig angewendet: " & _
                            lo.ListColumns(c).name & " / " & CStr(cell.value)
                    End If
                End If
            Next c


            
            If automated Then
                ' Presets wurden bereits angewendet.
                ' Ergebnisse bleiben in IN[STAGE] und OUT[Live].
                Application.CalculateFull
            
            Else ' Bestehendes natives Verhalten.
                Log_Info "Scenario simulieren:", ProgMsg(done + 1, n, scenName, "")
                Application.DisplayStatusBar = True
                Application.StatusBar = False
                DoEvents
                Application.CalculateFull
                lr.Range(1, idxTime).value = Now
                lr.Range(1, idxTime).NumberFormat = "yyyy-mm-dd hh:mm:ss"
                Application.StatusBar = ProgMsg(done + 1, n, scenName, "Speichern")
                Log_Info "Scenario speichern:", scenName
                save scenName, _
                    doIN:=IsTrueish(lr.Range(1, idxSave).value), _
                    doCalcFirst:=False
            
            End If
            If Not automated Then
                
                If IsTrueish(lr.Range(1, idxExport).value) Then
                    Application.StatusBar = ProgMsg(done + 1, n, scenName, "Zeitreihe exportieren")
                    Log_Info "Zeitreihe exportieren:", scenName
    
                    targetPath = SanitizeFileName(scenName) & ".xlsx"

                    Export_Timestep_Data targetPath
                End If
            End If

            done = done + 1
            lr.Range(1, idxSim).value = False
            DoEvents
        End If
    Next lr

    Log_Info "Batch abgeschlossen:", done & " / " & n
    GoTo CleanExit

ErrHandler:
    errText = "Szenario: " & scenName & vbCrLf & _
              "Fehler " & Err.Number & ": " & Err.Description
    On Error Resume Next
    If Not logScope Is Nothing Then Log_Error scenName, errText
    On Error GoTo 0

CleanExit:
    On Error Resume Next
    Application.StatusBar = False
    Set logScope = Nothing
    Set appGuard = Nothing
    On Error GoTo 0

    If automated And Len(errText) > 0 Then
        Err.Raise vbObjectError + 2299, _
            "RunScenariosAutomated", errText
    End If

    ScenarioBatch = (Len(errText) = 0 And done = n And n > 0)

    If Not automated Then
        If Len(errText) > 0 Then
            MsgBox "Batch abgebrochen:" & vbCrLf & errText & _
                   vbCrLf & "Abgeschlossen: " & done & " / " & n, _
                   vbExclamation, "PEExcel"
        Else
            MsgBox "Batch abgeschlossen: " & done & " / " & n, _
                   vbInformation, "PEExcel"
        End If
    End If

End Function



Private Function ProgMsg(ByVal done As Long, ByVal total As Long, _
                         ByVal scenName As String, ByVal phase As String) As String
    Dim pct As Double
    If total > 0 Then pct = done / total
    ProgMsg = done & "/" & total & " (" & Format$(pct, "0%") & ") – " & phase & " – " & scenName
End Function

