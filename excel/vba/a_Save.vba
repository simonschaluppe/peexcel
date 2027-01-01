Option Explicit

'callback for "Aktuelle Eingabe als neue Variante speichern
Sub CallSave()
        'Neuer Save-Dialog (User Form)
    saveVariant.ProjectName.value = Range("ka_projektname")
    saveVariant.VariantName.value = Range("ka_variantenname")
    saveVariant.Show
End Sub
Sub AskSave()
        'Neuer Save-Dialog (User Form)
    saveVariant.ProjectName.value = Range("ka_projektname")
    saveVariant.VariantName.value = Range("ka_variantenname")
    saveVariant.Show
End Sub

Public Function save(ByVal colName As String, _
                     Optional ByVal doIN As Boolean = True, _
                     Optional ByVal doOUT As Boolean = True, _
                     Optional ByVal doCalcFirst As Boolean = True, _
                     Optional ByVal doPresetRecordsValidation As Boolean = True) As Boolean
    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope

    Set appGuard = b_AppState.BeginFastMode("save")
    Set logScope = Log_Begin("save: " & colName)
    
    On Error GoTo EH
    
    If doCalcFirst Then
        Log_Info "Simuliere...", ""
        Application.CalculateFull
    End If
    
    If doIN Then
        If doPresetRecordsValidation Then
            ValidatePresetRecords purgeOnMismatch:=True
        End If
        
        SaveColumnToTable sheetName:="IN", tableName:="IN", _
                          sourceColName:="STAGE", targetColName:=colName
    End If

    If doOUT Then
        SaveColumnToTable "OUT", "OUT", "Live", colName
    End If

    save = True
    Log_Info "Variante speichern", "Erfolgreich!"

CleanExit:
    Exit Function

EH:
    save = False
    Log_Error "Speichern fehlgeschlagen", Err.Description
    Resume CleanExit
End Function

Public Sub testSaveConstruction()
    saveConstruction ("test save construction ()")
End Sub

Public Function saveConstruction(ByVal colName As String) As Boolean
    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope

    Set appGuard = b_AppState.BeginFastMode("save Construction")
    Set logScope = Log_Begin("save construction: " & colName)
    
    On Error GoTo EH
    
    Log_Info "Simuliere...", ""
    Application.CalculateFull

        
    SaveColumnToTable sheetName:="LCA_Bauweisen", tableName:="Presets_construction_type_table", _
                          sourceColName:="Live", targetColName:=colName

    saveConstruction = True
    Log_Info "Variante speichern", "Erfolgreich!"

CleanExit:
    Exit Function

EH:
    saveConstruction = False
    Log_Error "Speichern fehlgeschlagen", Err.Description
    Resume CleanExit
End Function


Sub SaveColumnToTable(sheetName As String, _
                      tableName As String, _
                      sourceColName As String, _
                      targetColName As String, _
                      Optional sourceWB As Workbook, _
                      Optional rename_target As String = "")
                      
    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope

    Set appGuard = b_AppState.BeginFastMode("SaveColumnToTable")
    Set logScope = Log_Begin("SaveColumnToTable")

    Dim ws As Worksheet, tbl As ListObject
    Dim dstWs As Worksheet
    Dim dstTbl As ListObject
    Dim srcCol As ListColumn, dstCol As ListColumn
    Dim headerCell As Range, newColRange As Range
    Dim lastColIndex As Long, lastRow As Long
    Dim srcRange As Range
    Dim sourceColIndex As Long
    Dim i As Long

    ' Use local or external workbook
    If sourceWB Is Nothing Then
        Set ws = ThisWorkbook.Sheets(sheetName)
    Else
        Set ws = sourceWB.Sheets(sheetName)
    End If

    ' Check if the source is a list object (table) or just a range
    On Error Resume Next
    Set tbl = ws.ListObjects(tableName)
    
    ResetTableFilters tbl
    
    On Error GoTo 0

    ' If source is from an external workbook with no ListObject (table), use UsedRange
    If tbl Is Nothing Then
        ' Assuming external project book where range must be manually set
        sourceColIndex = -1
        
        ' Loop through the first row in UsedRange to find the column by name
        For i = 1 To ws.UsedRange.Columns.count
            If ws.UsedRange.Cells(1, i).value = sourceColName Then
                sourceColIndex = i
                Exit For
            End If
        Next i
        Set srcRange = ws.UsedRange.Offset(1, sourceColIndex - 1).Resize(ws.UsedRange.Rows.count - 1, 1)
        lastRow = srcRange.Rows.count
        
    Else
        ' If it's a ListObject, use the table's column
        Set srcCol = tbl.ListColumns(sourceColName)
        If srcCol Is Nothing Then
            Log_Error sourceColName, "Source column not found in table '" & tableName
            Exit Sub
        End If
        Set srcRange = srcCol.DataBodyRange
        lastRow = tbl.ListRows.count
    End If

    ' === Now write into the current workbook's version ===
    Set dstWs = ThisWorkbook.Sheets(sheetName)
    Set dstTbl = dstWs.ListObjects(tableName)
    ResetTableFilters tbl

    Set dstCol = EnsureColumn(dstTbl, targetColName)
    dstCol.DataBodyRange.value = srcRange.Value2
    
    If Not rename_target = "" Then
        dstCol.name = rename_target
    End If
    
End Sub


' ============================================================
' EINGABE ÜBERNEHMEN
' ============================================================

Public Sub ApplyCurrentInputToScenarios()
    Dim sourceCell As Range
    Dim tbl As ListObject
    Dim selected As Collection
    Dim stageRow As Long
    Dim inputValue As Variant
    Dim col As Variant

    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope

    Dim answer As VbMsgBoxResult
    Dim errText As String

    On Error GoTo EH

    ' Aktive Zelle vor dem Öffnen des Dialogs merken.
    Set sourceCell = ActiveCell

    If Not (sourceCell.Worksheet.Parent Is ThisWorkbook) Then
        Err.Raise vbObjectError + 33300, , _
            "Bitte eine Eingabezelle des Tools auswählen."
    End If

    Set logScope = Log_Begin("Eingabe übernehmen")
    Set tbl = getTable("IN")

    ' Entsprechende IN-Zeile identifizieren.
    stageRow = FindStageRowForSourceCell(sourceCell)

    If stageRow = 0 Then
        Err.Raise vbObjectError + 33301, , _
            "Die aktive Eingabezelle konnte keiner " & _
            "IN[STAGE]-Variable zugeordnet werden."
    End If

    inputValue = sourceCell.Value2

    Set selected = SelectScenarios( _
        dialogTitle:="Eingabe auf Varianten übertragen")

    If selected Is Nothing Then GoTo CleanExit

    ' Erst nach dem Auswahldialog in FastMode wechseln.
    Set appGuard = b_AppState.BeginFastMode( _
        "Eingabe übernehmen")

    For Each col In selected
        If StrComp(CStr(col), "Default", _
                   vbBinaryCompare) = 0 Then

            Err.Raise vbObjectError + 33303, , _
                "Default kann nicht als Ziel verwendet werden."
        End If

        ' Zielspalten anhand ihres eindeutigen Namens prüfen.
        If tbl.ListColumns(CStr(col)).Index <= _
           tbl.ListColumns("Default").Index Then

            Err.Raise vbObjectError + 33304, , _
                "Ungültige Zielspalte: " & CStr(col)
        End If
    Next col

    ' Alle Ziele sind validiert; nun schreiben.
    For Each col In selected
        tbl.ListColumns(CStr(col)).DataBodyRange. _
            Cells(stageRow, 1).Value2 = inputValue

        Log_Info "Input übernommen", _
            CStr(col) & " / Zeile " & stageRow
    Next col

    Log_Info "Result", _
        "Eingabe auf " & selected.count & _
        " Varianten übertragen."

    Set appGuard = Nothing
    Set logScope = Nothing

    answer = MsgBox( _
        "Die Eingabe wurde auf " & selected.count & _
        " Varianten übertragen." & vbCrLf & vbCrLf & _
        "Die Ergebnisse werden erst nach erneuter " & _
        "Simulation aktualisiert." & vbCrLf & _
        "Die Simulation lädt nacheinander die ausgewählten " & _
        "Varianten in STAGE." & vbCrLf & vbCrLf & _
        "Diese Varianten jetzt simulieren?", _
        vbYesNo + vbQuestion + vbDefaultButton2, _
        "Ergebnisse aktualisieren")

    If answer = vbYes Then
        SimulateScenarioColumns selected
    End If

    RefreshRibbon
    Exit Sub

CleanExit:
    Exit Sub

EH:
    errText = Err.Description

    On Error Resume Next
    Log_Warn "Eingabe übernehmen", errText

    On Error GoTo 0

End Sub


' ============================================================
' QUELLZELLE -> IN[STAGE]-ZEILE
' ============================================================

Private Function FindStageRowForSourceCell( _
    ByVal sourceCell As Range) As Long

    Dim tbl As ListObject
    Dim varNameCol As Range
    Dim stageCol As Range

    Dim i As Long
    Dim varName As String
    Dim namedCell As Range
    Dim referencedCell As Range
    Dim formulaText As String
    Dim addressText As String

    Set tbl = getTable("IN")

    Set varNameCol = tbl.ListColumns( _
        "var_name").DataBodyRange

    Set stageCol = tbl.ListColumns( _
        "STAGE").DataBodyRange

    For i = 1 To tbl.ListRows.count

        ' Auch direkte Auswahl in IN[STAGE] unterstützen.
        If SameCell(sourceCell, stageCol.Cells(i, 1)) Then
            FindStageRowForSourceCell = i
            Exit Function
        End If

        varName = CStr(varNameCol.Cells(i, 1).Value2)

        ' A: Named Range entspricht der Eingabezelle.
        Set namedCell = Nothing

        On Error Resume Next
        Set namedCell = ThisWorkbook.names( _
            varName).RefersToRange
        On Error GoTo 0

        If Not namedCell Is Nothing Then
            If SameCell(sourceCell, namedCell) Then
                FindStageRowForSourceCell = i
                Exit Function
            End If

            ' B: Named Range enthält die Adresse der Eingabezelle.
            If namedCell.Cells.CountLarge = 1 Then
                If Not IsError(namedCell.Value2) Then
                    addressText = Trim$(CStr(namedCell.Value2))

                    Set referencedCell = Nothing
                    On Error Resume Next
                    Set referencedCell = Application.Range(addressText)
                    On Error GoTo 0

                    If SameCell(sourceCell, referencedCell) Then
                        FindStageRowForSourceCell = i
                        Exit Function
                    End If
                End If
            End If
        End If

        ' C: STAGE verwendet eine direkte Zellreferenz.
        ' Indirekte Formeln werden hier nicht aufgelöst.
        formulaText = stageCol.Cells(i, 1).Formula

        If Left$(formulaText, 1) = "=" Then
            Set referencedCell = Nothing

            On Error Resume Next
            Set referencedCell = Application.Range( _
                Mid$(formulaText, 2))
            On Error GoTo 0

            If SameCell(sourceCell, referencedCell) Then
                FindStageRowForSourceCell = i
                Exit Function
            End If
        End If

    Next i
End Function


Private Function SameCell( _
    ByVal a As Range, _
    ByVal b As Range) As Boolean

    If a Is Nothing Then Exit Function
    If b Is Nothing Then Exit Function

    If a.Cells.CountLarge <> 1 Then Exit Function
    If b.Cells.CountLarge <> 1 Then Exit Function

    If Not (a.Parent Is b.Parent) Then Exit Function

    SameCell = (a.Address = b.Address)
End Function



