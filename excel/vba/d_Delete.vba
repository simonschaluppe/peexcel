
Option Explicit

' ============================================================
' Scenario deletion (IN / OUT)
'
' IN:  fixed columns end with "Default".
' OUT: fixed columns end with "Default".
'
' Scenario columns must follow the respective anchor.
' The bulk worker preserves the existing Value2-based
' compaction approach; scenario columns are assumed to hold
' values, not formulas that need to be retained as formulas.
' ============================================================

Private Const IN_TABLE_NAME As String = "IN"
Private Const OUT_TABLE_NAME As String = "OUT"
Private Const IN_LAST_BASE_COLUMN As String = "Default"
Private Const OUT_LAST_BASE_COLUMN As String = "Default"


' ============================================================
' Ribbon entry point: select existing IN scenarios.
' Deletion normally applies to both IN and OUT.
' ============================================================
Public Sub DeleteSelectedScenarios()

    Dim selected As Collection
    Dim col As Variant

    Set selected = SelectScenarios(dialogTitle:="Varianten löschen")
    If selected Is Nothing Then Exit Sub
    If selected.count = 0 Then Exit Sub

    For Each col In selected
        If StrComp(CStr(col), "Default", vbBinaryCompare) = 0 Then
            MsgBox "Default kann nicht gelöscht werden.", vbExclamation
            Exit Sub
        End If
    Next col

    If MsgBox( _
        selected.count & " Varianten dauerhaft aus IN und OUT löschen?" & _
        vbCrLf & "Bitte vorher die Arbeitsmappe speichern.", _
        vbYesNo + vbQuestion + vbDefaultButton2, _
        "Varianten löschen") <> vbYes Then Exit Sub

    DeleteScenarios selected, silent:=False
    RefreshRibbon

End Sub


' ============================================================
' Public deletion API.
'
' - Default: remove each selected scenario from both tables.
' - An IN scenario must exist when deleteIN=True.
' - A missing OUT scenario is normal (not yet simulated).
' - OUT-only orphans are handled by the purge utility.
' - Validates BOTH tables before modifying either.
' - On run-time errors, tries to restore BOTH tables.
' ============================================================
Public Sub DeleteScenarios( _
    ByVal selectedCols As Collection, _
    Optional ByVal deleteIN As Boolean = True, _
    Optional ByVal deleteOUT As Boolean = True, _
    Optional ByVal silent As Boolean = True)

    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope

    Dim tblIN As ListObject
    Dim tblOUT As ListObject
    Dim existingIN As Collection
    Dim existingOUT As Collection
    Dim missingIN As Long
    Dim missingOUT As Long
    Dim inAnchor As Long
    Dim outAnchor As Long

    Dim inOriginalTableRange As Range
    Dim outOriginalTableRange As Range
    Dim inScenarioRange As Range
    Dim outScenarioRange As Range
    Dim inOriginalValues As Variant
    Dim outOriginalValues As Variant
    Dim inTouched As Boolean
    Dim outTouched As Boolean

    Dim deletedIN As Long
    Dim deletedOUT As Long
    Dim errNumber As Long
    Dim errDescription As String
    Dim rollbackProblem As String
    Dim detail As String

    If selectedCols Is Nothing Then Exit Sub
    If selectedCols.count = 0 Then Exit Sub

    On Error GoTo ErrHandler

    If Not deleteIN And Not deleteOUT Then
        Err.Raise vbObjectError + 33000, "DeleteScenarios", _
                  "Mindestens eine Tabelle muss zum Löschen ausgewählt sein."
    End If

    Set appGuard = b_AppState.BeginFastMode("Varianten löschen")
    Set logScope = Log_Begin("Varianten löschen")

    ' Preflight: validate selection and protected columns in all
    ' requested tables before any workbook change is made.
    If deleteIN Then
        Set tblIN = getTable("IN")
        inAnchor = ScenarioAnchorIndex(tblIN, IN_LAST_BASE_COLUMN)
        Set existingIN = ExistingScenarioColumns( _
            tblIN, inAnchor, selectedCols, False, missingIN)
    End If

    If deleteOUT Then
        Set tblOUT = getTable("OUT")
        outAnchor = ScenarioAnchorIndex(tblOUT, OUT_LAST_BASE_COLUMN)
        Set existingOUT = ExistingScenarioColumns( _
            tblOUT, outAnchor, selectedCols, True, missingOUT)
    End If

    If deleteIN Then
        If existingIN.count > 0 Then
            CaptureScenarioSnapshot tblIN, inAnchor, _
                inOriginalTableRange, inScenarioRange, inOriginalValues
        End If
    End If

    If deleteOUT Then
        If existingOUT.count > 0 Then
            CaptureScenarioSnapshot tblOUT, outAnchor, _
                outOriginalTableRange, outScenarioRange, outOriginalValues
        End If
    End If

    Log_Info "Selection", CStr(selectedCols.count) & _
        " Einträge angefordert."

    If deleteIN Then
        deletedIN = existingIN.count
        If deletedIN > 0 Then
            inTouched = True
            CompactScenarioTable tblIN, inAnchor, existingIN
        End If
    End If

    If deleteOUT Then
        deletedOUT = existingOUT.count
        If deletedOUT > 0 Then
            outTouched = True
            CompactScenarioTable tblOUT, outAnchor, existingOUT
        End If
    End If

    ' Deleting IN columns changes the schema location and makes
    ' previously cached STAGE destinations potentially stale.
    If deletedIN > 0 Then ClearStageTargetCache

    Log_Info "Result", _
        "IN gelöscht=" & deletedIN & _
        "; OUT gelöscht=" & deletedOUT & _
        "; OUT nicht vorhanden=" & missingOUT & "."

    If Not silent Then
        detail = "IN: " & deletedIN & " Spalten gelöscht." & vbCrLf & _
                 "OUT: " & deletedOUT & " Spalten gelöscht."
        If missingOUT > 0 Then
            detail = detail & vbCrLf & _
                missingOUT & " Varianten hatten noch keine OUT-Spalte."
        End If
        MsgBox detail, vbInformation, "Varianten löschen"
    End If

CleanExit:
    Set logScope = Nothing
    Set appGuard = Nothing
    Exit Sub

ErrHandler:
    errNumber = Err.Number
    errDescription = Err.Description

    On Error Resume Next

    ' Restore both tables when an error occurs after editing
    ' begins (including an error during the OUT operation).
    If outTouched Then
        rollbackProblem = RestoreScenarioSnapshot( _
            tblOUT, outOriginalTableRange, _
            outScenarioRange, outOriginalValues)
        If Len(rollbackProblem) > 0 Then
            errDescription = errDescription & vbCrLf & _
                "OUT-Rollback: " & rollbackProblem
        End If
    End If

    If inTouched Then
        rollbackProblem = RestoreScenarioSnapshot( _
            tblIN, inOriginalTableRange, _
            inScenarioRange, inOriginalValues)
        If Len(rollbackProblem) > 0 Then
            errDescription = errDescription & vbCrLf & _
                "IN-Rollback: " & rollbackProblem
        End If
    End If

    If inTouched Then ClearStageTargetCache

    Log_Error "DeleteScenarios", "Fehler beim Löschen: " & errDescription

    Set logScope = Nothing
    Set appGuard = Nothing
    On Error GoTo 0

    Err.Raise errNumber, "DeleteScenarios", errDescription

End Sub


' ============================================================
' Maintenance-only cleanup for OUT scenarios without IN match.
'
' Default is dry run. Actual purge requires explicit
' dryRun:=False AND a confirmation dialog.
' No Ribbon UI is required.
' ============================================================
Public Sub PurgeOrphanOUTScenarios( _
    Optional ByVal dryRun As Boolean = True)

    Dim logScope As CLogScope
    Dim tblIN As ListObject
    Dim tblOUT As ListObject
    Dim inAnchor As Long
    Dim outAnchor As Long
    Dim knownIN As Object
    Dim orphanCols As Collection
    Dim colName As String
    Dim i As Long
    Dim logged As Long

    Set logScope = Log_Begin("OUT-Varianten bereinigen")

    Set tblIN = getTable("IN")
    Set tblOUT = getTable("OUT")

    inAnchor = ScenarioAnchorIndex(tblIN, IN_LAST_BASE_COLUMN)
    outAnchor = ScenarioAnchorIndex(tblOUT, OUT_LAST_BASE_COLUMN)

    Set knownIN = CreateObject("Scripting.Dictionary")
    knownIN.CompareMode = vbBinaryCompare

    For i = inAnchor + 1 To tblIN.ListColumns.count
        knownIN(CStr(tblIN.ListColumns(i).name)) = True
    Next i

    Set orphanCols = New Collection

    For i = outAnchor + 1 To tblOUT.ListColumns.count
        colName = CStr(tblOUT.ListColumns(i).name)
        If Not knownIN.Exists(colName) Then orphanCols.Add colName
    Next i

    Log_Info "OUT cleanup", _
        "IN-Varianten=" & (tblIN.ListColumns.count - inAnchor) & _
        "; OUT-Varianten=" & (tblOUT.ListColumns.count - outAnchor) & _
        "; verwaiste OUT-Varianten=" & orphanCols.count & "."

    For i = 1 To orphanCols.count
        If logged < 25 Then
            Log_Info "Orphan OUT", CStr(orphanCols(i))
            logged = logged + 1
        End If
    Next i

    If orphanCols.count > logged Then
        Log_Info "OUT cleanup", _
            CStr(orphanCols.count - logged) & _
            " weitere verwaiste OUT-Varianten (nicht einzeln protokolliert)."
    End If

    If dryRun Then
        Log_Info "OUT cleanup", "Dry run: keine Spalten gelöscht."
        Exit Sub
    End If

    If orphanCols.count = 0 Then Exit Sub

    If MsgBox( _
        orphanCols.count & " verwaiste OUT-Varianten dauerhaft löschen?" & _
        vbCrLf & "Bitte vorher die Arbeitsmappe speichern.", _
        vbYesNo + vbExclamation + vbDefaultButton2, _
        "OUT-Varianten bereinigen") <> vbYes Then
        Log_Info "OUT cleanup", "Löschung abgebrochen."
        Exit Sub
    End If

    DeleteScenarios orphanCols, deleteIN:=False, _
        deleteOUT:=True, silent:=True

    Log_Info "OUT cleanup", _
        CStr(orphanCols.count) & " verwaiste OUT-Varianten gelöscht."

End Sub


' ============================================================
' Backward-compatible API; now removes IN and OUT by default.
' ============================================================
Public Sub deleteColumnFromTable( _
    ByVal selectedCols As Collection, _
    Optional ByVal silent As Boolean = True)

    DeleteScenarios selectedCols, silent:=silent

End Sub


' ============================================================
' Helpers
' ============================================================

Private Function ScenarioAnchorIndex( _
    ByVal tbl As ListObject, _
    ByVal anchorColumnName As String) As Long

    Dim lc As ListColumn

    If tbl.ShowTotals Then
        Err.Raise vbObjectError + 33010, "ScenarioAnchorIndex", _
                  "Ergebniszeilen werden in Tabelle '" & tbl.name & _
                  "' nicht unterstützt."
    End If

    Set lc = tbl.ListColumns(anchorColumnName)

    If StrComp(lc.name, anchorColumnName, vbBinaryCompare) <> 0 Then
        Err.Raise vbObjectError + 33014, "ScenarioAnchorIndex", _
                  "Falsche Schreibweise der Basis-Spalte '" & _
                  anchorColumnName & "' in Tabelle '" & tbl.name & "'."
    End If

    ScenarioAnchorIndex = lc.Index

End Function


' Validate and deduplicate requested scenario names for a table.
' allowMissing=True is important for OUT columns not yet created.
Private Function ExistingScenarioColumns( _
    ByVal tbl As ListObject, _
    ByVal anchorIndex As Long, _
    ByVal selectedCols As Collection, _
    ByVal allowMissing As Boolean, _
    ByRef missingCount As Long) As Collection

    Dim found As Collection
    Dim included() As Boolean
    Dim item As Variant
    Dim colName As String
    Dim lc As ListColumn

    ReDim included(1 To tbl.ListColumns.count)
    Set found = New Collection

    For Each item In selectedCols
        colName = CStr(item)
        If Len(Trim$(colName)) = 0 Then
            Err.Raise vbObjectError + 33015, "ExistingScenarioColumns", _
                      "Ein leerer Variantenname wurde übergeben."
        End If

        Set lc = Nothing
        On Error Resume Next
        Set lc = tbl.ListColumns(colName)
        Err.Clear
        On Error GoTo 0

        If lc Is Nothing Then
            If allowMissing Then
                missingCount = missingCount + 1
            Else
                Err.Raise vbObjectError + 33011, _
                    "ExistingScenarioColumns", _
                    "Variante in '" & tbl.name & "' nicht gefunden: " & colName
            End If
        Else
            If StrComp(lc.name, colName, vbBinaryCompare) <> 0 Then
                Err.Raise vbObjectError + 33012, _
                    "ExistingScenarioColumns", _
                    "Spaltenname stimmt nicht exakt überein: " & colName
            End If

            If lc.Index <= anchorIndex Then
                Err.Raise vbObjectError + 33013, _
                    "ExistingScenarioColumns", _
                    "Geschützte Spalte in '" & tbl.name & "': " & colName
            End If

            If Not included(lc.Index) Then
                included(lc.Index) = True
                found.Add colName
            End If
        End If
    Next item

    Set ExistingScenarioColumns = found

End Function


' Read complete scenario region, including its header row.
Private Sub CaptureScenarioSnapshot( _
    ByVal tbl As ListObject, _
    ByVal anchorIndex As Long, _
    ByRef originalTableRange As Range, _
    ByRef scenarioRange As Range, _
    ByRef originalValues As Variant)

    Dim scenarioCount As Long

    scenarioCount = tbl.ListColumns.count - anchorIndex
    If scenarioCount <= 0 Then Exit Sub

    Set originalTableRange = tbl.Range
    Set scenarioRange = tbl.Range.Cells(1, anchorIndex + 1).Resize( _
        tbl.Range.Rows.count, scenarioCount)

    originalValues = ReadRange2D(scenarioRange)

End Sub


' Bulk-delete columns from one table, preserving original order.
' Caller is responsible for preflight validation and rollback.
Private Sub CompactScenarioTable( _
    ByVal tbl As ListObject, _
    ByVal anchorIndex As Long, _
    ByVal columnsToDelete As Collection)

    Dim flags() As Boolean
    Dim item As Variant
    Dim originalColCount As Long
    Dim originalScenarioCount As Long
    Dim remainingCount As Long
    Dim deletedCount As Long
    Dim rowCount As Long
    Dim scenarioRange As Range
    Dim targetRange As Range
    Dim sourceValues As Variant
    Dim compactedValues As Variant
    Dim lc As ListColumn
    Dim colIdx As Long
    Dim sourceIdx As Long
    Dim targetIdx As Long
    Dim r As Long

    If columnsToDelete.count = 0 Then Exit Sub

    originalColCount = tbl.ListColumns.count
    originalScenarioCount = originalColCount - anchorIndex
    rowCount = tbl.Range.Rows.count

    ReDim flags(1 To originalColCount)

    For Each item In columnsToDelete
        Set lc = tbl.ListColumns(CStr(item))
        If Not flags(lc.Index) Then
            flags(lc.Index) = True
            deletedCount = deletedCount + 1
        End If
    Next item

    remainingCount = originalScenarioCount - deletedCount

    Set scenarioRange = tbl.Range.Cells(1, anchorIndex + 1).Resize( _
        rowCount, originalScenarioCount)
    sourceValues = ReadRange2D(scenarioRange)

    If remainingCount > 0 Then
        ReDim compactedValues(1 To rowCount, 1 To remainingCount)

        For colIdx = anchorIndex + 1 To originalColCount
            If Not flags(colIdx) Then
                sourceIdx = colIdx - anchorIndex
                targetIdx = targetIdx + 1
                For r = 1 To rowCount
                    compactedValues(r, targetIdx) = _
                        sourceValues(r, sourceIdx)
                Next r
            End If
        Next colIdx
    End If

    Log_Info tbl.name, CStr(deletedCount) & " Spalten löschen; " & _
        CStr(remainingCount) & " bleiben erhalten."

    ' Maintain the original fast compaction strategy.
    tbl.Resize tbl.Range.Resize(rowCount, anchorIndex)
    scenarioRange.ClearContents

    If remainingCount > 0 Then
        Set targetRange = scenarioRange.Cells(1, 1).Resize( _
            rowCount, remainingCount)
        targetRange.Value2 = compactedValues
    End If

    tbl.Resize tbl.Range.Resize(rowCount, originalColCount - deletedCount)

End Sub


' Always return a 2D array, even for a one-cell source range.
Private Function ReadRange2D(ByVal rng As Range) As Variant

    Dim singleValue(1 To 1, 1 To 1) As Variant

    If rng.Cells.CountLarge = 1 Then
        singleValue(1, 1) = rng.Value2
        ReadRange2D = singleValue
    Else
        ReadRange2D = rng.Value2
    End If

End Function


' Best-effort restoration of a previously captured table.
' Returns a description of any rollback failures.
Private Function RestoreScenarioSnapshot( _
    ByVal tbl As ListObject, _
    ByVal originalTableRange As Range, _
    ByVal scenarioRange As Range, _
    ByRef originalValues As Variant) As String

    Dim problem As String

    On Error Resume Next

    Err.Clear
    tbl.Resize originalTableRange
    If Err.Number <> 0 Then
        problem = "Tabellenbreite: " & Err.Description
    End If

    Err.Clear
    scenarioRange.Value2 = originalValues
    If Err.Number <> 0 Then
        If Len(problem) > 0 Then problem = problem & "; "
        problem = problem & "Werte: " & Err.Description
    End If

    On Error GoTo 0
    RestoreScenarioSnapshot = problem

End Function


