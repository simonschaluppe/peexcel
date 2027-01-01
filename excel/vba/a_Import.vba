Option Explicit
Private Const PV_CUSTOM_START_COL As Long = 24
Private Const PV_CUSTOM_END_COL As Long = 40


' =========================
' Entry point
' =========================
Public Sub ImportDialog()
    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope

    Dim importWB As Workbook, existingWB As Workbook
    Dim importPath As Variant
    Dim importableCols As Collection
    Dim selectedCols As Collection
    Dim importedCols As New Collection
    
    Dim col As Variant
    Dim loIN As ListObject
    Dim existingCol As ListColumn
    Dim overwriteNames As String
    Dim failedCount As Long
    Dim logSchema As Boolean

    On Error GoTo EH

    Set logScope = Log_Begin("ImportDialog")

    importPath = Application.GetOpenFilename( _
        "Excel Files (*.xlsx), *.xlsx", , _
        "Projekt-Datei wählen")

    If VarType(importPath) = vbBoolean Then Exit Sub

    For Each existingWB In Application.Workbooks
        If StrComp(existingWB.fullName, _
                   CStr(importPath), vbTextCompare) = 0 Then
            Set importWB = existingWB
            Exit For
        End If
    Next existingWB

    If importWB Is Nothing Then
        Set importWB = Workbooks.Open(CStr(importPath))
    End If

    If Not getInputColumnsFromProjectFile( _
            importWB, importableCols) Then
        Log_Error "Import", _
            "Keine importierbaren Projekt-Varianten gefunden."
        Exit Sub
    End If

    ' New shared scenario picker.
    Set selectedCols = SelectImportColumns( _
        importableCols, "Projekt-Import: Varianten wählen")

    If selectedCols Is Nothing Then Exit Sub

    Set loIN = getTable("IN")
    overwriteNames = ""

    For Each col In selectedCols
        Set existingCol = Nothing

        If TryGetTableColumn(loIN, CStr(col), existingCol) Then
            overwriteNames = overwriteNames & _
                             "• " & CStr(col) & vbCrLf
        End If
    Next col

    If Len(overwriteNames) > 0 Then
        If MsgBox( _
            "Die folgenden Varianten existieren bereits " & _
            "und werden überschrieben:" & vbCrLf & vbCrLf & _
            overwriteNames & vbCrLf & _
            "Möchten Sie fortsetzen?", _
            vbYesNo + vbExclamation + vbDefaultButton2, _
            "Bestehende Varianten überschreiben?") <> vbYes Then

            Log_Info "ImportDialog", "Import abgebrochen."
            Exit Sub
        End If
    End If

    Set appGuard = b_AppState.BeginFastMode("ImportDialog")

    ' Log source/target schema differences once per project.
    logSchema = True

    For Each col In selectedCols
        If ImportScenario(importWB, CStr(col), logSchema) Then
            importedCols.Add CStr(col)
        Else
            failedCount = failedCount + 1
        End If

        logSchema = False
    Next col

    ' Optional PV profile import.
    Dim pvOK As Boolean
    pvOK = ImportCustomProfiles( _
        importWB, importedCols, _
        tableName:="pv_profiles", _
        customRangeName:="custom_profiles_pv_profiles", _
        sourceSheetName:="PV-Import", _
        profileVarName:="PV_profile_name", _
        activeVarName:="PV_mode_is_simple", _
        activeValue:=False)
        
    ' === Custom Signals ===
    Dim signalsOK As Boolean
    signalsOK = ImportCustomProfiles( _
        importWB, importedCols, _
        tableName:="Signals", _
        customRangeName:="custom_profiles_signals", _
        sourceSheetName:="Signals", _
        profileVarName:="FLEX_signal_name", _
        activeVarName:="FLEX_is_used", _
        activeValue:=True)

    Log_Info "Import abgeschlossen", _
        importedCols.count & " erfolgreich, " & _
        failedCount & " fehlgeschlagen."

    Set appGuard = Nothing

    MsgBox importedCols.count & " Variante(n) importiert." & _
           IIf(failedCount > 0, _
               vbCrLf & failedCount & " Import(e) fehlgeschlagen.", _
               "") & vbCrLf & vbCrLf & _
           "Details siehe LOG.", _
           IIf(failedCount > 0, vbExclamation, vbInformation), _
           "Projekt-Import"

    If MsgBox( _
        "Projektdatei '" & importWB.name & "' schließen?", _
        vbYesNo + vbQuestion, _
        "Projekt-Import") = vbYes Then

        importWB.Close False
    End If

    If importedCols.count = 0 Then Exit Sub
    
    If Not signalsOK Or Not pvOK Then
        MsgBox "Profilimport unvollständig. Bitte LOG prüfen.", _
            vbExclamation
        Exit Sub
    End If

    If MsgBox( _
        "Sollen die importierten Varianten jetzt simuliert werden?" & _
        vbCrLf & vbCrLf & _
        "Hinweis: Fehlende Eingabewerte werden beim Laden " & _
        "durch Defaults ergänzt und beim Speichern " & _
        "in die Variante übernommen.", _
        vbYesNo + vbQuestion + vbDefaultButton2, _
        "Varianten simulieren?") = vbYes Then
        
        ClearStageTargetCache
    
        For Each col In importedCols
    
            load_IN_Column CStr(col), _
                reuseCache:=True
    
        Next col

    End If

    Exit Sub

EH:
    Log_Error "ImportDialog", Err.Description
    Set appGuard = Nothing
End Sub

' =========================
' Scenario import logic
' =========================
Public Function ImportScenario( _
    ByVal importWB As Workbook, _
    ByVal scenarioColName As String, _
    Optional ByVal logSchema As Boolean = True) As Boolean

    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope

    Dim d As Object
    Dim sourceKA As Object
    Dim targetRows As Object

    Dim loIN As ListObject
    Dim lcTarget As ListColumn
    Dim lcKa As ListColumn
    Dim lcVar As ListColumn
    Dim existingCol As ListColumn

    Dim arrOut() As Variant
    Dim nRows As Long
    Dim r As Long
    Dim k As Variant
    Dim keyName As String
    Dim rowName As String
    Dim kaValue As String

    Dim importedCount As Long
    Dim emptyCount As Long
    Dim missingCount As Long
    Dim unknownCount As Long

    Dim sourceValue As Variant

    ImportScenario = False
    On Error GoTo EH

    Set logScope = Log_Begin( _
        "ImportScenario: " & scenarioColName)

    Set appGuard = b_AppState.BeginFastMode( _
        "ImportScenario: " & scenarioColName)

    ' Read all source variables, regardless of ka.
    Set d = DictFromImportINColumn( _
        importWB, scenarioColName, sourceKA, logSchema)

    If d Is Nothing Then Exit Function

    Set loIN = getTable("IN")
    ResetTableFilters loIN

    Set lcVar = loIN.ListColumns("var_name")
    Set lcKa = loIN.ListColumns("ka")

    nRows = loIN.ListRows.count
    If nRows = 0 Then
        Log_Error scenarioColName, "IN-Tabelle ist leer."
        Exit Function
    End If

    ' Build target mapping and detect duplicate var_names.
    Set targetRows = CreateObject("Scripting.Dictionary")
    targetRows.CompareMode = vbTextCompare

    For r = 1 To nRows
        If IsError(lcVar.DataBodyRange.Cells(r, 1).Value2) Then
            Log_Error scenarioColName, _
                "Ungültiger var_name in Zielzeile " & r
            Exit Function
        End If

        rowName = Trim$(CStr( _
            lcVar.DataBodyRange.Cells(r, 1).Value2))

        If Len(rowName) > 0 Then
            If targetRows.Exists(rowName) Then
                Log_Error rowName, _
                    "Doppelter var_name im Zielschema."
                Exit Function
            End If

            targetRows.Add rowName, r
        End If
    Next r

    ' Prevent overwriting schema/base columns.
    Set existingCol = Nothing

    If TryGetTableColumn(loIN, scenarioColName, existingCol) Then
        If existingCol.Index <= _
           loIN.ListColumns("Default").Index Then

            Log_Error scenarioColName, _
                "Zielspalte ist keine gültige Varianten-Spalte."
            Exit Function
        End If
    End If

    ' Log classification differences only once per project.
    If logSchema Then
        LogImportKADifferences sourceKA, targetRows, lcKa
    End If

    ' Start with a completely empty scenario.
    ReDim arrOut(1 To nRows, 1 To 1)

    For Each k In d.Keys
        keyName = CStr(k)

        ' Version metadata are not scenario input values.
        Select Case LCase$(keyName)
            Case "", "settings_tool_version", _
                 "scenario_version", "input_version_number"
                GoTo NextKey
        End Select

        If Not targetRows.Exists(keyName) Then
            unknownCount = unknownCount + 1

            Log_Warn keyName, _
                "Variable nicht im Zielschema vorhanden. " & _
                "Quellwert: " & ImportValueText(d(k))
            GoTo NextKey
        End If

        r = CLng(targetRows(keyName))
        sourceValue = d(k)

        ' Preserve actual source value, including Empty/Error.
        arrOut(r, 1) = sourceValue
        importedCount = importedCount + 1

        If IsError(sourceValue) Then
            emptyCount = emptyCount + 1
            Log_Warn keyName, _
                "Fehlerwert aus Quelldatei übernommen."

        ElseIf IsEmpty(sourceValue) Then
            emptyCount = emptyCount + 1

        ElseIf VarType(sourceValue) = vbString Then
            If Len(Trim$(CStr(sourceValue))) = 0 Then
                emptyCount = emptyCount + 1
            End If
        End If

NextKey:
    Next k

    ' Report missing source variables that the current tool loads.
    For Each k In targetRows.Keys
        keyName = CStr(k)
        r = CLng(targetRows(keyName))

        kaValue = ImportValueText( _
            lcKa.DataBodyRange.Cells(r, 1).Value2)

        If kaValue = "1" Or kaValue = "2" Then
            If Not d.Exists(keyName) Then
                missingCount = missingCount + 1

                Log_Warn keyName, _
                    "Variable fehlt in Quelldatei. " & _
                    "Zielwert bleibt leer."
            End If
        End If
    Next k

    ' All validations are complete. Only now modify target.
    Set lcTarget = EnsureColumn(loIN, scenarioColName)

    If lcTarget Is Nothing Then
        Log_Error scenarioColName, _
            "Zielspalte konnte nicht erstellt werden."
        Exit Function
    End If

    lcTarget.DataBodyRange.Value2 = arrOut

    Log_Info scenarioColName, _
        "Import erfolgreich: " & importedCount & _
        " Werte übernommen, " & _
        emptyCount & " leer/fehlerhaft, " & _
        missingCount & " fehlende Eingaben, " & _
        unknownCount & " unbekannte Variablen."

    ImportScenario = True
    Exit Function

EH:
    Log_Error scenarioColName, _
        "Import fehlgeschlagen: " & Err.Description
    ImportScenario = False
End Function

Private Function GetImportVersionInfo(ByVal d As Object) As String
    Dim s As String, v As String

    If d.Exists("settings_tool_version") Then
        v = Trim$(CStr(d("settings_tool_version")))
        If Len(v) > 0 Then
            GetImportVersionInfo = "settings_tool_version=" & v
            Exit Function
        End If
    End If

    If d.Exists("tool_version") Then
        v = Trim$(CStr(d("tool_version")))
        If Len(v) > 0 Then s = "tool_version=" & v
    End If
    If d.Exists("input_version_number") Then
        v = Trim$(CStr(d("input_version_number")))
        If Len(v) > 0 Then
            If Len(s) > 0 Then s = s & ", "
            s = s & "input_version_number=" & v
        End If
    End If

    If Len(s) = 0 Then s = "keine Versionsinformation gefunden"
    GetImportVersionInfo = s
End Function

Public Function ImportCustomProfiles( _
    ByVal importWB As Workbook, _
    ByVal scenarioCols As Collection, _
    ByVal tableName As String, _
    ByVal customRangeName As String, _
    ByVal sourceSheetName As String, _
    ByVal profileVarName As String, _
    Optional ByVal activeVarName As String = "", _
    Optional ByVal activeValue As Boolean = True _
) As Boolean

    Dim tbl As ListObject
    Dim customHeaders As Range
    Dim sourceWS As Worksheet
    Dim sourceData As Range
    Dim targetCol As ListColumn
    Dim headerCell As Range

    Dim profileNames As Collection
    Dim profile As Variant
    Dim profileName As String

    Dim startIndex As Long, endIndex As Long
    Dim sourceIndex As Long, nRows As Long
    Dim allOK As Boolean

    On Error GoTo EH

    allOK = True

    ' === Collect referenced profiles ===

    Set profileNames = CollectReferencedProfiles( _
        scenarioCols, profileVarName, _
        activeVarName, activeValue)

    If profileNames.count = 0 Then
        ImportCustomProfiles = True
        Exit Function
    End If

    ' === Resolve target table and Custom slots ===

    Set tbl = getTable(tableName)

    Set customHeaders = GetCustomProfileHeaders( _
        tableName, customRangeName)

    If customHeaders.Areas.count <> 1 Then
        Err.Raise vbObjectError + 2142, _
            "ImportCustomProfiles", _
            "Custom range must be contiguous."
    End If

    startIndex = customHeaders.Column - _
        tbl.HeaderRowRange.Column + 1

    endIndex = startIndex + customHeaders.Columns.count - 1

    nRows = tbl.ListRows.count

    If nRows = 0 Then
        Err.Raise vbObjectError + 2140, _
            "ImportCustomProfiles", _
            "Empty target table: " & tableName
    End If

    ' === Resolve optional source worksheet ===

    On Error Resume Next
    Set sourceWS = importWB.Worksheets(sourceSheetName)
    On Error GoTo EH

    ' === Process referenced profiles ===

    For Each profile In profileNames

        profileName = CStr(profile)

        Set targetCol = Nothing
        Set sourceData = Nothing
        sourceIndex = 0

        ' Check existing target profile
        If TryGetTableColumn(tbl, profileName, targetCol) Then
            Set headerCell = tbl.HeaderRowRange.Cells( _
                1, targetCol.Index)
        End If

        ' Find profile in source worksheet
        If Not sourceWS Is Nothing Then
            sourceIndex = FindProfileSourceColumn( _
                sourceWS, profileName)
        End If

        ' === No exported profile: use local data ===

        If sourceIndex = 0 Then

            If targetCol Is Nothing Then

                Log_Warn tableName, _
                    "Required profile missing: " & profileName

                allOK = False

            ElseIf Application.count( _
                targetCol.DataBodyRange) <> nRows Then

                Log_Warn tableName, _
                    "Local profile incomplete: " & profileName

                allOK = False

            Else

                Log_Info tableName, _
                    "Using local profile: " & profileName

                If Not Application.Intersect( _
                    headerCell, customHeaders) Is Nothing Then

                    Log_Warn tableName, _
                        "Custom profile absent from export. " & _
                        "Reusing local data: " & profileName

                End If

            End If

            GoTo NextProfile

        End If

        ' === Validate source data ===

        If sourceWS.Cells(sourceWS.Rows.count, _
            sourceIndex).End(xlUp).Row <> nRows + 1 Then

            Log_Warn tableName, _
                "Invalid profile length: " & profileName

            allOK = False
            GoTo NextProfile

        End If

        Set sourceData = sourceWS.Cells(2, sourceIndex) _
            .Resize(nRows, 1)

        If Application.count(sourceData) <> nRows Then

            Log_Warn tableName, _
                "Invalid profile values: " & profileName

            allOK = False
            GoTo NextProfile

        End If

        ' === Resolve target column ===

        If Not targetCol Is Nothing Then

            ' Identical profile: no changes needed
            If ProfileDataMatches( _
                sourceData, targetCol.DataBodyRange) Then

                Log_Info tableName, _
                    "Identical profile reused: " & profileName

                GoTo NextProfile

            End If

            ' Protect standard profiles
            If Application.Intersect( _
                headerCell, customHeaders) Is Nothing Then

                Log_Warn tableName, _
                    "Protected profile conflict: " & profileName

                allOK = False
                GoTo NextProfile

            End If

            ' Confirm overwrite
            If MsgBox( _
                "Profil '" & profileName & _
                "' existiert bereits mit anderen Daten." & _
                vbCrLf & vbCrLf & _
                "Alle referenzierenden Varianten sind betroffen." & _
                vbCrLf & "Profil überschreiben?", _
                vbYesNo + vbExclamation + vbDefaultButton2, _
                tableName & ": Profilimport") <> vbYes Then

                Log_Warn tableName, _
                    "Overwrite declined: " & profileName

                allOK = False
                GoTo NextProfile

            End If

        Else

            ' Reuse existing TableUtils function
            Set targetCol = FindFirstEmptyTableColumn( _
                tbl, startIndex, endIndex)

            If targetCol Is Nothing Then

                Log_Warn tableName, _
                    "No free Custom slot: " & profileName

                allOK = False
                GoTo NextProfile

            End If

        End If

        ' === Write profile ===

        targetCol.DataBodyRange.Value2 = sourceData.Value2
        targetCol.name = profileName

        Log_Info tableName, _
            "Profile imported: " & profileName

NextProfile:
    Next profile

    ImportCustomProfiles = allOK
    Exit Function

EH:
    Log_Error "ImportCustomProfiles", _
        tableName & ": " & Err.Description

    ImportCustomProfiles = False

End Function


' =========================
' PV
' =========================


Private Sub ImportPVProfiles(ByVal importWB As Workbook)
    Dim importableCols As Collection, selectedProfiles As Collection
    Dim pvTable As ListObject
    Dim profile As Variant
    Dim existingCol As ListColumn, targetCol As ListColumn
    Dim nextOverwriteIndex As Long
    Dim suppressOverwritePrompts As Boolean
    Dim overwriteAnswer As VbMsgBoxResult
    Dim oldName As String
    Dim wsPV As Worksheet
    
    ' PV-Import is optional if no detailed PV scenarios were exported.
    On Error Resume Next
    Set wsPV = importWB.Worksheets("PV-Import")
    On Error GoTo 0

    If wsPV Is Nothing Then
        Log_Info "PV", "No PV-Import sheet. Skipping PV profiles."
        Exit Sub
    End If
    
    If Not getPVColumnsFromProjectFile(importWB, importableCols) Then
        Log_Warn "PV", "Keine importierbaren PV-Varianten gefunden. Stellen Sie sicher, dass die PV-Zeitreihen in einem Sheet namens 'PV-Import' in der Projektdatei abgelegt sind."
        Exit Sub
    End If

    Set selectedProfiles = SelectImportColumns( _
    importableCols, "PV-Import: Varianten wählen")
    
    If selectedProfiles Is Nothing Then Exit Sub

    Set pvTable = getTable("pv_profiles")
    If PV_CUSTOM_START_COL < 1 Or PV_CUSTOM_END_COL > pvTable.ListColumns.count Or PV_CUSTOM_START_COL > PV_CUSTOM_END_COL Then
        Log_Error "PV", "Ungültiger Custom-PV-Spaltenbereich: " & PV_CUSTOM_START_COL & ".." & PV_CUSTOM_END_COL
        Exit Sub
    End If

    nextOverwriteIndex = PV_CUSTOM_START_COL

    For Each profile In selectedProfiles
        Set existingCol = Nothing
        If TryGetTableColumn(pvTable, CStr(profile), existingCol) Then
            If existingCol.Index < PV_CUSTOM_START_COL Or existingCol.Index > PV_CUSTOM_END_COL Then
                Log_Warn CStr(profile), "Profilname entspricht einer geschützten PV-Spalte außerhalb des Custom-Importbereichs. Profil übersprungen."
                GoTo NextProfile
            End If
            SaveColumnToTable "PV-Import", "pv_profiles", sourceColName:=CStr(profile), targetColName:=existingCol.name, sourceWB:=importWB
            Log_Info CStr(profile), "Bestehendes PV-Profil überschrieben."
            GoTo NextProfile
        End If

        Set targetCol = FindFirstEmptyTableColumn(pvTable, PV_CUSTOM_START_COL, PV_CUSTOM_END_COL)
        If Not targetCol Is Nothing Then
            SaveColumnToTable "PV-Import", "pv_profiles", sourceColName:=CStr(profile), targetColName:=targetCol.name, sourceWB:=importWB, rename_target:=CStr(profile)
            Log_Info CStr(profile), "PV-Profil in freien Slot importiert."
            GoTo NextProfile
        End If

        If suppressOverwritePrompts Then
            Log_Warn CStr(profile), "Kein freier PV-Profil-Slot verfügbar. Profil übersprungen."
            GoTo NextProfile
        End If

        If nextOverwriteIndex > PV_CUSTOM_END_COL Then
            Log_Warn CStr(profile), "Keine weiteren PV-Profil-Slots zum Überschreiben verfügbar."
            GoTo NextProfile
        End If

        Set targetCol = pvTable.ListColumns(nextOverwriteIndex)
        oldName = targetCol.name
        overwriteAnswer = MsgBox("Alle benutzerdefinierten PV-Profil-Slots sind belegt." & vbCrLf & vbCrLf & "Bestehendes Profil: " & oldName & vbCrLf & "Neues Profil: " & CStr(profile) & vbCrLf & vbCrLf & "Soll das bestehende Profil überschrieben werden?", vbYesNo + vbQuestion + vbDefaultButton2, "PV-Profil überschreiben?")

        If overwriteAnswer = vbNo Then
            suppressOverwritePrompts = True
            Log_Warn CStr(profile), "PV-Profil nicht importiert. Weitere Überschreib-Abfragen werden unterdrückt."
            GoTo NextProfile
        End If

        SaveColumnToTable "PV-Import", "pv_profiles", sourceColName:=CStr(profile), targetColName:=oldName, sourceWB:=importWB, rename_target:=CStr(profile)
        Log_Info CStr(profile), "PV-Profil '" & oldName & "' überschrieben."
        nextOverwriteIndex = nextOverwriteIndex + 1
NextProfile:
    Next profile
End Sub


Private Function DictFromImportINColumn( _
    ByVal importWB As Workbook, _
    ByVal scenarioColName As String, _
    ByRef sourceKA As Object, _
    Optional ByVal logSchema As Boolean = True) As Object

    Dim ws As Worksheet
    Dim ur As Range
    Dim idxVar As Long, idxKa As Long, idxVal As Long
    Dim c As Long, r As Long
    Dim d As Object
    Dim varName As String
    Dim headerName As String

    On Error GoTo EH
    Set sourceKA = Nothing

    Set ws = importWB.Worksheets("IN")
    Set ur = ws.UsedRange

    If ur.Rows.count < 2 Then
        Log_Error "Import", "Quelldatei enthält keine IN-Daten."
        Exit Function
    End If

    For c = 1 To ur.Columns.count
        If IsError(ur.Cells(1, c).Value2) Then
            Log_Error "Import", "Ungültige IN-Spaltenüberschrift."
            Exit Function
        End If

        headerName = Trim$(CStr(ur.Cells(1, c).Value2))

        Select Case LCase$(headerName)
            Case "var_name"
                idxVar = c
            Case "ka"
                idxKa = c
        End Select

        If StrComp(headerName, scenarioColName, _
                   vbBinaryCompare) = 0 Then
            idxVal = c
        End If
    Next c

    If idxVar = 0 Or idxVal = 0 Then
        Log_Error "Import", _
            "Erforderliche Spalten fehlen: var_name / " & _
            scenarioColName
        Exit Function
    End If

    If idxKa = 0 And logSchema Then
        Log_Warn "Import", _
            "Quellspalte 'ka' fehlt. Import erfolgt " & _
            "trotzdem anhand von var_name."
    End If

    Set d = CreateObject("Scripting.Dictionary")
    d.CompareMode = vbTextCompare

    Set sourceKA = CreateObject("Scripting.Dictionary")
    sourceKA.CompareMode = vbTextCompare

    For r = 2 To ur.Rows.count

        If IsError(ur.Cells(r, idxVar).Value2) Then
            Log_Error "Import", _
                "Ungültiger var_name in Quellzeile " & _
                ur.Cells(r, idxVar).Row
            Exit Function
        End If

        varName = Trim$(CStr(ur.Cells(r, idxVar).Value2))
        If Len(varName) = 0 Then GoTo NextRow

        If d.Exists(varName) Then
            Log_Error varName, _
                "Doppelter var_name in Quellzeile " & _
                ur.Cells(r, idxVar).Row & _
                ". Import abgebrochen."
            Exit Function
        End If

        ' No ka filtering.
        d.Add varName, ur.Cells(r, idxVal).Value2

        If idxKa > 0 Then
            sourceKA.Add varName, _
                ImportValueText(ur.Cells(r, idxKa).Value2)
        End If

NextRow:
    Next r

    Set DictFromImportINColumn = d
    Exit Function

EH:
    Log_Error "DictFromImportINColumn", Err.Description
    Set DictFromImportINColumn = Nothing
End Function


Function getInputColumnsFromProjectFile(exportWB As Workbook, ByRef InputCols As Collection) As Boolean
    getInputColumnsFromProjectFile = GetImportableColumnsFromProjectFile( _
        exportWB, _
        "IN", _
        InputCols, _
        ignore_cols:=GetIgnoredINCols() _
    )
End Function

Function getPVColumnsFromProjectFile(exportWB As Workbook, ByRef PVCols As Collection) As Boolean
    getPVColumnsFromProjectFile = GetImportableColumnsFromProjectFile( _
        exportWB, _
        "PV-Import", _
        PVCols, _
        ignore_cols:=Array("", "hallo") _
    )
End Function


Function GetImportableColumnsFromProjectFile( _
    exportWB As Workbook, _
    sheet_name As String, _
    ByRef importableCols As Collection, _
    ignore_cols As Variant) As Boolean

    Dim ws As Worksheet
    Dim ignoreDict As Object
    Dim v As Variant
    Dim rawName As String, key As String
    Dim c As Long, lastCol As Long

    Set importableCols = New Collection
    Set ignoreDict = CreateObject("Scripting.Dictionary")
    ignoreDict.CompareMode = vbTextCompare

    For Each v In ignore_cols
        key = LCase$(Trim$(Replace(CStr(v), Chr(160), " ")))
        If Len(key) > 0 Then ignoreDict(key) = True
    Next v

    On Error Resume Next
    Set ws = exportWB.Worksheets(sheet_name)
    On Error GoTo 0
    If ws Is Nothing Then
        Log_Error "GetImportableColumnsFromProjectFile: ", "sheet not found:" & sheet_name
        Exit Function
    End If

    lastCol = ws.Cells(1, ws.Columns.count).End(xlToLeft).Column

    For c = 1 To lastCol
        rawName = CStr(ws.Cells(1, c).value)
        key = LCase$(Trim$(Replace(rawName, Chr(160), " ")))

        If Len(key) > 0 Then
            If ignoreDict.Exists(key) Then
                Debug.Print "  ignored: [" & rawName & "]"
            Else
                importableCols.Add Trim$(rawName)
                Debug.Print "  added:   [" & rawName & "]"
            End If
        End If
    Next c

    Debug.Print "GetImportableColumnsFromProjectFile: importableCols.Count=" & importableCols.count
    GetImportableColumnsFromProjectFile = (importableCols.count > 0)
End Function



Private Function ShowImportColumnPicker(ByVal importableCols As Collection, Optional ByVal name As String = "Projekt-Import: Varianten Wählen") As Collection
    Dim selectedCols As New Collection
    Dim i As Long

    With frmImportColumnSelector.lstImportColumns
        .Clear
        For i = 1 To importableCols.count
            .AddItem importableCols(i)
        Next i
    End With

    frmImportColumnSelector.Tag = "import"
    frmImportColumnSelector.caption = name
    frmImportColumnSelector.Show

    With frmImportColumnSelector.lstImportColumns
        For i = 0 To .ListCount - 1
            If .selected(i) Then selectedCols.Add .List(i)
        Next i
    End With

    If selectedCols.count > 0 Then Set ShowImportColumnPicker = selectedCols
End Function


Private Function ImportValueText(ByVal v As Variant) As String
    If IsError(v) Then
        ImportValueText = "#ERROR"
    ElseIf IsNull(v) Or IsEmpty(v) Then
        ImportValueText = ""
    Else
        ImportValueText = Trim$(CStr(v))
    End If
End Function


Private Sub LogImportKADifferences( _
    ByVal sourceKA As Object, _
    ByVal targetRows As Object, _
    ByVal targetKA As ListColumn)

    Dim k As Variant
    Dim srcKA As String, dstKA As String
    Dim rowIndex As Long
    Dim mismatchCount As Long

    If sourceKA Is Nothing Then Exit Sub

    For Each k In sourceKA.Keys

        Select Case LCase$(CStr(k))
            Case "settings_tool_version", _
                 "scenario_version", _
                 "input_version_number"
                GoTo NextKey
        End Select

        If Not targetRows.Exists(CStr(k)) Then
            GoTo NextKey
        End If

        rowIndex = CLng(targetRows(CStr(k)))

        srcKA = CStr(sourceKA(k))
        dstKA = ImportValueText( _
            targetKA.DataBodyRange.Cells(rowIndex, 1).Value2)

        If StrComp(srcKA, dstKA, vbTextCompare) <> 0 Then
            mismatchCount = mismatchCount + 1

            Log_Warn CStr(k), _
                "ka-Abweichung: Quelle=[" & srcKA & _
                "], Ziel=[" & dstKA & _
                "]. Wert wird trotzdem importiert."
        End If

NextKey:
    Next k

    Log_Info "Import-Schema", _
        mismatchCount & " ka-Abweichungen erkannt."
End Sub

Private Function SelectImportColumns( _
    ByVal availableColumns As Collection, _
    ByVal dialogTitle As String) As Collection

    Dim headers() As String
    Dim i As Long
    Dim dlg As Object

    If availableColumns Is Nothing Then Exit Function
    If availableColumns.count = 0 Then Exit Function

    ReDim headers(0 To availableColumns.count - 1)

    For i = 1 To availableColumns.count
        headers(i - 1) = CStr(availableColumns(i))
    Next i

    ' Adjust this name to your actual new UserForm.
    Set dlg = VBA.UserForms.Add("frmScenarioPicker")

    dlg.Configure headers, Nothing, True, dialogTitle
    dlg.Show vbModal

    If dlg.Confirmed Then
        Set SelectImportColumns = dlg.SelectedColumns
    End If

    Unload dlg
End Function


