
Option Explicit

Private Const DEPLOY_PASSWORD As String = "[REDACTED]"
Private Const DEPLOY_OUTPUT_REL_PATH As String = "\..\tool\ka_PEQ_Nachweistool.xlsb"

Public Sub DeployWorkbook_DryRun()
    DeployWorkbookCore dryRun:=True
End Sub

Public Sub DeployWorkbook()
    DeployWorkbookCore dryRun:=False
End Sub

Private Sub DeployWorkbookCore(ByVal dryRun As Boolean)
    Dim version As String
    Dim basePath As String
    Dim backupPath As String
    Dim deployPath As String
    Dim response As VbMsgBoxResult
    
    Dim logScope As CLogScope
    Set logScope = Log_Begin("DeployWorkbook" & IIf(dryRun, " DRY RUN", ""), showIfEntries:=True)
    
    On Error GoTo EH
    
    version = CStr(ThisWorkbook.names("settings_tool_version").RefersToRange.value)
    basePath = ThisWorkbook.Path
    
    backupPath = basePath & "\..\..\data\exports\ka_project_backup_" & version & ".xlsx"
    deployPath = basePath & DEPLOY_OUTPUT_REL_PATH
    
    Log_Info "Deploy mode", IIf(dryRun, "DRY RUN - no workbook changes will be made", "LIVE DEPLOYMENT")
    Log_Info "Version", version
    Log_Info "Backup path", backupPath
    Log_Info "Deploy path", deployPath
    
    '-----------------------------------------------------
    ' 0. Pre-check named ranges
    '-----------------------------------------------------
    Log_Info "Step 0", "Checking IN/OUT named ranges"
    Check_IN_Names
    Check_OUT_Names
    
    '-----------------------------------------------------
    ' 0.a Validate IN schema before modifying workbook
    '-----------------------------------------------------
    Log_Info "Step 0.a", "Validating IN schema"
    
    If Not Deploy_TestINSchema() Then
        Log_Error "Deployment", _
            "IN-Schema-Validierung fehlgeschlagen. " & _
            "Deployment abgebrochen."
        GoTo CleanExit
    End If
        
    '-----------------------------------------------------
    ' 0.a Format STAGE cells
    '-----------------------------------------------------
    FormatINStageByKA dryRun
    
    If dryRun Then
        Log_Info "Export Schema", "Would export schema"
    Else
        Export_Schema
    End If
    
    '-----------------------------------------------------
    ' 1. Backup current projects
    '-----------------------------------------------------
    If dryRun Then
        Log_Info "Backup", "Would export project backup to: " & backupPath
    Else
        response = MsgBox( _
            "Tool deployment requires backup of currently saved projects." & vbCrLf & vbCrLf & _
            "Create backup now?", _
            vbYesNo + vbQuestion, _
            "Create project backup" _
        )
        
        If response = vbNo Then
            Log_Warn "Deploying without ExportBackup", "User skipped required project backup."
        Else
            Log_Info "Backup", "Exporting project backup"
            ExportProject ArrayToCollection(GetVariantHeaders()), backupPath
        End If
    End If
    
    '-----------------------------------------------------
    ' Reset selection dropdown cells to show "Auswählen"
    '-----------------------------------------------------
    Deploy_ResetSelectionNamedRanges dryRun
    
    '-----------------------------------------------------
    ' Hide non-deploy sheets
    '-----------------------------------------------------
    If Not Deploy_HideNonDeploySheets(dryRun) Then
        Log_Warn "Deploy sheets", "Could not complete deploy sheet visibility step."
    End If
    
    '-----------------------------------------------------
    ' Protect worksheets (doesn't seem to work with diagrams etc)
    '-----------------------------------------------------
     
    ' Deploy_ProtectSheets dryRun
    
    '-----------------------------------------------------
    ' Delete blacklisted sheets
    '-----------------------------------------------------
    Deploy_DeleteBlacklistedSheets dryRun
    
    '-----------------------------------------------------
    ' Delete blacklisted sheets
    '-----------------------------------------------------
    Deploy_Reset_Settings dryRun
    
    '-----------------------------------------------------
    ' Delete scenarios
    '-----------------------------------------------------
    If dryRun Then
        Log_Info "Delete Scenarios", "Would delete non-default Scenarios"
    Else
        DeleteSelectedScenarios
    End If
    
    '-----------------------------------------------------
    ' Delete Custom Profiles
    '-----------------------------------------------------
    If dryRun Then
        Log_Info "Delete Custom Signals", "Would delete non-default Flexibility Signals"
        Log_Info "Delete Custom Signals", "Would delete non-default PV Profiles"
    Else
        Call PurgeCustomProfiles( _
            tableName:="Signals", _
            customRangeName:="custom_profiles_signals", _
            defaultNamePrefix:="Custom Signal ")
        Call PurgeCustomProfiles( _
            tableName:="pv_profiles", _
            customRangeName:="custom_profiles_pv_profiles", _
            defaultNamePrefix:="Custom PV ")
    End If
    
    '-----------------------------------------------------
    ' Run workbook tests
    '-----------------------------------------------------
    Dim testsPassed As Boolean
    
    testsPassed = Deploy_RunTests()
    
    If Not testsPassed Then
        If dryRun Then
            Log_Warn "Dry run", "Deployment tests failed."
        Else
            response = MsgBox( _
                "Deployment tests failed. See LOG for details." & vbCrLf & vbCrLf & _
                "Do you want to deploy anyway?", _
                vbYesNo + vbExclamation, _
                "Test Failures" _
            )
    
            If response = vbNo Then
                Log_Warn "Deploy cancelled", "User cancelled because deployment tests failed."
                GoTo CleanExit
            End If
        End If
    End If
    
    '-----------------------------------------------------
    ' Save deployed workbook
    '-----------------------------------------------------
    If dryRun Then
        Log_Info "SaveAs", "Would save deployed workbook to: " & deployPath
    Else
        response = MsgBox( _
            "Current version is " & version & "." & vbCrLf & vbCrLf & _
            "Deploy workbook now?", _
            vbYesNo + vbQuestion, _
            "Tool Version" _
        )
        
        If response = vbNo Then
            Log_Warn "Deploy cancelled", "User cancelled before SaveAs."
            GoTo CleanExit
        End If
        
        ThisWorkbook.SaveAs deployPath
        Log_Info "Deploy complete", deployPath
        MsgBox "Workbook deployed successfully!", vbInformation
    End If

CleanExit:
    RefreshRibbon
    ShowLogSheet
    Exit Sub

EH:
    Log_Error "DeployWorkbook", Err.Description
    ShowLogSheet
End Sub

Private Sub Deploy_ResetSelectionNamedRanges(ByVal dryRun As Boolean)
    Dim nm As name
    Dim rng As Range
    Dim shortName As String
    
    Dim oldEvents As Boolean
    oldEvents = Application.enableEvents
    On Error GoTo ErrHandler
    
    If Not dryRun Then Application.enableEvents = False
    
    For Each nm In ThisWorkbook.names
        shortName = ShortNameFromFullName(nm.name)

        If InStr(1, shortName, "_selection_", vbTextCompare) > 0 Then
            Set rng = Nothing

            On Error Resume Next
            Set rng = nm.RefersToRange
            On Error GoTo ErrHandler
            
            If rng Is Nothing Then
                Log_Warn shortName, "Selection named range konnte nicht aufgelöst werden."

            ElseIf dryRun Then
                Log_Info shortName, _
                    "Would reset " & rng.Address(External:=True) & " to 'Auswählen'"

            Else
                If rng.MergeCells Then
                    rng.MergeArea.Cells(1, 1).value = "Auswählen"
                Else
                    rng.value = "Auswählen"
                End If

                Log_Info shortName, _
                    "Reset " & rng.Address(External:=True) & " to 'Auswählen'"
            End If
        End If
    Next nm
    
CleanExit:
    Application.enableEvents = oldEvents
    Exit Sub

ErrHandler:
    Log_Error "Deploy_ResetSelectionNamedRanges", Err.Description
    Resume CleanExit

End Sub

Private Function Deploy_HideNonDeploySheets(ByVal dryRun As Boolean) As Boolean
    Dim rng As Range
    Dim ws As Worksheet
    Dim shouldBeVisible As Boolean
    
    Deploy_HideNonDeploySheets = False
    
    On Error Resume Next
    Set rng = ThisWorkbook.names("deploy_sheet_names").RefersToRange
    On Error GoTo 0
    
    If rng Is Nothing Then
        Log_Error "deploy_sheet_names", "Named range not found."
        Exit Function
    End If
    
    For Each ws In ThisWorkbook.Worksheets
        shouldBeVisible = (Application.CountIf(rng, ws.name) > 0)
        
        If dryRun Then
            Log_Info "Sheet visibility " & ws.name, _
                 IIf(shouldBeVisible, "would be VISIBLE", "would be hidden")
        Else
            SetSheetVisibility ws.name, shouldBeVisible
        End If
    Next ws
    
    Deploy_HideNonDeploySheets = True
End Function

Private Sub Deploy_ProtectSheets(ByVal dryRun As Boolean)
    Dim ws As Worksheet
    
    If Not dryRun Then
        response = MsgBox( _
            "Protect sheets?", _
            vbYesNo + vbExclamation, _
            "Deploy Protection" _
        )
        
        If response = vbNo Then
            Log_Warn "Protect Sheets cancelled", "User cancelled sheet protection."
            Exit Sub
        End If
    End If
    
    For Each ws In ThisWorkbook.Worksheets
        If dryRun Then
            Log_Info "Protect sheet " & ws.name, "would be PROTECTED"
        Else
            ws.Protect Password:=DEPLOY_PASSWORD
            Log_Info "Protect sheet", ws.name & " protected"
        End If
    Next ws
End Sub

Private Sub Deploy_DeleteBlacklistedSheets(ByVal dryRun As Boolean)
    Dim ws As Worksheet
    Dim blacklist As Variant
    
    blacklist = Array( _
        "SIM", "Dashboard", "PHPP", "EAW Input", "English Input", _
        "Solar", "Pkm", "PECO2", "KontextD", "KontextM", "KontextO" _
    )
    
    For Each ws In ThisWorkbook.Worksheets
        If Not IsError(Application.Match(ws.name, blacklist, 0)) Then
            If dryRun Then
                Log_Info "Delete sheet " & ws.name, "would be DELETED"
            Else
                Log_Info "Delete sheet" & ws.name, "deleted!"
                ws.Delete
            End If
        End If
    Next ws
    
End Sub

Public Sub Deploy_Reset_Settings(ByVal dryRun As Boolean)
    If dryRun Then
        Log_Info "Reset Popup Settings", "popup_infos = False"
        Log_Info "Reset Popup Settings", "popup_warnings = True"
        Log_Info "Reset Popup Settings", "popup_errors = True"
    Else
        ThisWorkbook.names("popup_infos").RefersToRange.value = False
        ThisWorkbook.names("popup_warnings").RefersToRange.value = True
        ThisWorkbook.names("popup_errors").RefersToRange.value = True
    End If
    
End Sub

'=========================================================
' Deployment test container
' Add future deploy tests here.
'=========================================================
Public Function Deploy_RunTests() As Boolean
    Dim allPassed As Boolean
    Dim logScope As CLogScope
    Set logScope = Log_Begin("RunTests", showIfEntries:=True)
    
    allPassed = True

    Log_Info "Tests", "Started"

    If Not Deploy_TestNamedRanges() Then
        allPassed = False
    End If

    ' Future tests go here:
    ' If Not Deploy_TestSomethingElse() Then allPassed = False

    If allPassed Then
        Log_Info "Deploy tests", "PASSED - all deployment tests passed."
    Else
        Log_Warn "Deploy tests", "FAILED - see log entries above."
    End If

    Deploy_RunTests = allPassed
End Function

Public Function Deploy_TestINSchema() As Boolean
    Dim lo As ListObject
    Dim colVar As Range, colKa As Range
    Dim seen As Object
    Dim i As Long, rowNr As Long
    Dim varName As String, kaValue As String
    Dim rawVar As Variant, rawKa As Variant
    Dim errorCount As Long, checkedCount As Long

    On Error GoTo EH
    Deploy_TestINSchema = False

    Set lo = getTable("IN")

    Set colVar = lo.ListColumns("var_name").DataBodyRange
    Set colKa = lo.ListColumns("ka").DataBodyRange

    Set seen = CreateObject("Scripting.Dictionary")
    seen.CompareMode = vbTextCompare

    Log_Info "IN Schema", "Validierung gestartet."

    For i = 1 To lo.ListRows.count
        rowNr = colVar.Cells(i, 1).Row
        rawVar = colVar.Cells(i, 1).Value2

        If IsError(rawVar) Then
            Log_Error "IN Schema", _
                "Zeile " & rowNr & ": Ungültiger var_name."
            errorCount = errorCount + 1
            GoTo NextRow
        End If

        varName = Trim$(Replace(CStr(rawVar), ChrW$(160), " "))
        If Len(varName) = 0 Then GoTo NextRow

        checkedCount = checkedCount + 1

        ' 1. Duplicate var_name
        If seen.Exists(varName) Then
            Log_Error varName, _
                "Doppelter var_name in IN. Zeilen " & _
                seen(varName) & " und " & rowNr
            errorCount = errorCount + 1
        Else
            seen.Add varName, rowNr
        End If

        ' Version metadata may exist without ka classification.
        Select Case LCase$(varName)
            Case "settings_tool_version", _
                 "scenario_version", _
                 "input_version_number"
                GoTo NextRow
        End Select

        ' 2. Missing ka classification
        rawKa = colKa.Cells(i, 1).Value2

        If IsError(rawKa) Then
            Log_Error varName, _
                "Zeile " & rowNr & ": Ungültiger ka-Wert."
            errorCount = errorCount + 1
            GoTo NextRow
        End If

        kaValue = Trim$(Replace(CStr(rawKa), ChrW$(160), " "))

        If Len(kaValue) = 0 Then
            Log_Error varName, _
                "Zeile " & rowNr & ": ka-Flag fehlt."
            errorCount = errorCount + 1
        End If

NextRow:
    Next i

    If errorCount = 0 Then
        Log_Info "IN Schema", _
            "PASSED: " & checkedCount & _
            " Variablen geprüft, keine Fehler."
        Deploy_TestINSchema = True
    Else
        Log_Error "IN Schema", _
            "FAILED: " & errorCount & _
            " Fehler bei " & checkedCount & " Variablen."
    End If

    Exit Function

EH:
    Log_Error "Deploy_TestINSchema", Err.Description
    Deploy_TestINSchema = False
End Function

Private Sub ShowLogSheet()
    On Error Resume Next
    ThisWorkbook.Worksheets("LOG").Visible = xlSheetVisible
    ThisWorkbook.Worksheets("LOG").Activate
    On Error GoTo 0
End Sub


