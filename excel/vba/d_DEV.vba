
Sub ClassifyStageInputsByEval()
    Dim ws As Worksheet
    Dim tableIN As ListObject
    Dim stageCol As ListColumn
    Dim inputCol As ListColumn
    Dim cell As Range
    Dim cellRef As Range
    Dim i As Long

    Set ws = ThisWorkbook.Sheets("IN")
    Set tableIN = ws.ListObjects("IN")
    Set stageCol = tableIN.ListColumns("STAGE")

    ' Ensure "ka input" column exists or create it
    On Error Resume Next
    Set inputCol = tableIN.ListColumns("ka")
    On Error GoTo 0

    For i = 1 To tableIN.ListRows.count
        Set cell = stageCol.DataBodyRange.Cells(i)

        If cell.HasFormula Then
            Set cellRef = Nothing
            On Error Resume Next
            Set cellRef = ws.Evaluate(cell.Formula)
            On Error GoTo 0

            If Not cellRef Is Nothing Then
                If TypeName(cellRef) = "Range" And cellRef.Cells.count = 1 Then
                    inputCol.DataBodyRange.Cells(i).value = 1 ' ? Single reference (even structured)
                Else
                    inputCol.DataBodyRange.Cells(i).value = 0 ' ? Formula but not single reference
                End If
            Else
                inputCol.DataBodyRange.Cells(i).value = 0 ' ? Invalid formula or not a reference
            End If

        ElseIf Not IsEmpty(cell.value) Then
            inputCol.DataBodyRange.Cells(i).value = 2 ' ? Static literal
        Else
            inputCol.DataBodyRange.Cells(i).value = 0 ' ? Empty or unknown
        End If
    Next i

    MsgBox "Classification complete using Evaluate method!"
End Sub
'=========================================================
' Entry points
'=========================================================

Public Sub Check_IN_Names()
    SyncTableNames "IN", "var_name", "STAGE", "log"
End Sub

Public Sub Check_OUT_Names()
    SyncTableNames "OUT", "var_name", "Live", "log"
End Sub

Public Sub Fix_IN_Names_From_VarNames()
    SyncTableNames "IN", "var_name", "STAGE", "name_to_var"
End Sub

Public Sub Fix_OUT_Names_From_VarNames()
    SyncTableNames "OUT", "var_name", "Live", "name_to_var"
End Sub

Public Sub Fix_IN_VarNames_From_Names()
    SyncTableNames "IN", "var_name", "STAGE", "var_to_name"
End Sub

Public Sub Fix_OUT_VarNames_From_Names()
    SyncTableNames "OUT", "var_name", "Live", "var_to_name"
End Sub

' Legacy wrapper, replaces old createVARNames/CreateNamedRangesFromTable
Public Sub createVARNames()
    SyncTableNames "VARS", "VAR", "VALUE", "name_to_var"
End Sub

'=========================================================
' Generic sync routine
'
' mode:
'   "log"         only log mismatches
'   "name_to_var" create/rename named range from table var column
'   "var_to_name" update table var column from existing named range
'=========================================================

Public Sub SyncTableNames( _
    ByVal tableName As String, _
    ByVal varColName As String, _
    ByVal valueColName As String, _
    Optional ByVal mode As String = "log" _
)
    Dim lo As ListObject
    Dim colVar As ListColumn
    Dim colValue As ListColumn
    Dim dictCellToName As Object

    Dim r As Long
    Dim varName As String
    Dim oldVarValue As String
    Dim valueCell As Range
    Dim cellKey As String

    Dim foundName As name
    Dim foundNameText As String
    Dim answer As VbMsgBoxResult

    Dim logScope As CLogScope

    Set logScope = Log_Begin("SyncTableNames:" & tableName)

    mode = LCase$(Trim$(mode))

    Select Case mode
        Case "log", "name_to_var", "var_to_name"
            ' ok
        Case Else
            Log_Error mode, "Ungültiger Modus. Erlaubt: log, name_to_var, var_to_name"
            Exit Sub
    End Select

    If mode <> "log" Then
        answer = MsgBox( _
            "This will modify named ranges or table values in table '" & tableName & "'. Proceed?", _
            vbYesNo + vbQuestion, _
            "Confirmation Required" _
        )
        If answer = vbNo Then Exit Sub
    End If

    Set lo = getTable(tableName)
    Set colVar = lo.ListColumns(varColName)
    Set colValue = lo.ListColumns(valueColName)

    If lo.ListRows.count = 0 Then Exit Sub

    Set dictCellToName = BuildNamedRangeDictionary(colValue.DataBodyRange)

    Log_Info "Named range sync started", _
             tableName & " / " & varColName & " / " & valueColName & " / mode=" & mode

    For r = 1 To lo.ListRows.count
        oldVarValue = CStr(colVar.DataBodyRange.Cells(r, 1).value)
        varName = Trim$(oldVarValue)
        Set valueCell = colValue.DataBodyRange.Cells(r, 1)

        cellKey = valueCell.Address(External:=True)

        Set foundName = Nothing
        foundNameText = vbNullString

        If dictCellToName.Exists(cellKey) Then
            Set foundName = dictCellToName(cellKey)
            foundNameText = ShortNameFromFullName(foundName.name)
        End If

        Select Case mode

            Case "log"
                If Len(varName) > 0 And foundName Is Nothing Then
                    Log_Warn varName, _
                        "Row " & valueCell.Row & ": Kein Named Range auf " & _
                        tableName & "[" & valueColName & "]"

                ElseIf Len(varName) = 0 And Not foundName Is Nothing Then
                    Log_Warn foundNameText, _
                        "Row " & valueCell.Row & ": Named Range vorhanden, aber " & varColName & " leer"

                ElseIf Len(varName) > 0 And Not foundName Is Nothing Then
                    If StrComp(varName, foundNameText, vbTextCompare) <> 0 Then
                        Log_Warn varName, _
                            "Row " & valueCell.Row & ": Mismatch. Named Range ist '" & foundNameText & "'"
                    End If
                End If

            Case "name_to_var"
                If Len(varName) = 0 Then
                    If Not foundName Is Nothing Then
                        Log_Warn foundNameText, _
                            "Row " & valueCell.Row & ": Skipped, " & _
                            varColName & " ist leer."
                    End If
            
                ElseIf foundName Is Nothing Then
                    On Error Resume Next
                    Err.Clear
            
                    ThisWorkbook.names.Add name:=varName, _
                        RefersTo:="=" & valueCell.Address(External:=True)
            
                    If Err.Number <> 0 Then
                        Log_Warn varName, _
                            "Row " & valueCell.Row & _
                            ": Named Range konnte nicht erstellt werden: " & _
                            Err.Description
                        Err.Clear
                    Else
                        Log_Info varName, _
                            "Row " & valueCell.Row & _
                            ": Named Range erstellt: '' -> '" & varName & _
                            "' | RefersTo: " & cellKey
                    End If
            
                    On Error GoTo 0
            
                ElseIf StrComp(varName, foundNameText, vbTextCompare) <> 0 Then
                    On Error Resume Next
                    Err.Clear
            
                    foundName.name = varName
            
                    If Err.Number <> 0 Then
                        Log_Warn varName, _
                            "Row " & valueCell.Row & _
                            ": Named Range konnte nicht umbenannt werden: " & _
                            Err.Description
                        Err.Clear
                    Else
                        Log_Info varName, _
                            "Row " & valueCell.Row & _
                            ": Named Range umbenannt: '" & foundNameText & _
                            "' -> '" & varName & _
                            "' | RefersTo: " & cellKey
                    End If
            
                    On Error GoTo 0
                End If
            
            Case "var_to_name"
                If Not foundName Is Nothing Then
                    If StrComp(varName, foundNameText, vbTextCompare) <> 0 Then
            
                        colVar.DataBodyRange.Cells(r, 1).value = foundNameText
            
                        Log_Info foundNameText, _
                            "Row " & valueCell.Row & _
                            ": " & varColName & " aktualisiert: '" & _
                            oldVarValue & "' -> '" & _
                            CStr(colVar.DataBodyRange.Cells(r, 1).value) & _
                            "' | Cell: " & _
                            colVar.DataBodyRange.Cells(r, 1).Address(External:=True)
            
                    End If
            
                ElseIf Len(varName) > 0 Then
                    Log_Warn varName, _
                        "Row " & valueCell.Row & _
                        ": Skipped, kein Named Range gefunden."
                End If

        End Select
    Next r

    Log_Info "Named range sync finished", tableName
End Sub



Sub ForceRebuildCalcChain()
    Application.CalculateFullRebuild
End Sub


Public Sub UpdateStageLinks()
    Dim ws As Worksheet, lo As ListObject
    Dim colFormel As ListColumn, colKa As ListColumn, colStage As ListColumn
    Dim i As Long, f As String, subAddr As String
    Dim cellFormel As Range, cellKA As Range, cellStage As Range
    Dim oldScr As Boolean, oldCalc As XlCalculation
    
    'Find table "IN" anywhere in the workbook
    For Each ws In ThisWorkbook.Worksheets
        On Error Resume Next
        Set lo = ws.ListObjects("IN")
        On Error GoTo 0
        If Not lo Is Nothing Then Exit For
    Next ws
    If lo Is Nothing Then
        MsgBox "Table 'IN' not found.", vbExclamation
        Exit Sub
    End If
    
    ' Required columns
    On Error GoTo MissingCols
    Set colFormel = lo.ListColumns("Formel")
    Set colKa = lo.ListColumns("ka")
    Set colStage = lo.ListColumns("STAGE")
    On Error GoTo 0
    
    oldScr = Application.screenUpdating: Application.screenUpdating = False
    oldCalc = Application.calculation:   Application.calculation = xlCalculationManual
    
    For i = 1 To lo.ListRows.count
        Set cellFormel = colFormel.DataBodyRange.Cells(i, 1)
        Set cellKA = colKa.DataBodyRange.Cells(i, 1)
        Set cellStage = colStage.DataBodyRange.Cells(i, 1)
    
        ' Always clear previous hyperlink first (if any)
        On Error Resume Next
        cellStage.Hyperlinks.Delete
        On Error GoTo 0
    
        ' Only when ka = 2 and Formel holds a valid simple reference
        If val(cellKA.Value2) = 2 Then
            ' Pick up the reference from Formel; accept real formulas or text like "=Sheet!A1"

            f = cellStage.Formula


    
            subAddr = Mid$(f, 2) ' drop leading "="
            cellStage.Hyperlinks.Add _
                Anchor:=cellStage, Address:="", SubAddress:=subAddr, _
                TextToDisplay:=IIf(Len(cellStage.text) = 0, subAddr, cellStage.text)

        End If
    Next i
    
CleanExit:
Application.calculation = oldCalc
Application.screenUpdating = oldScr
Exit Sub

MissingCols:
MsgBox "Missing required columns: 'Formel', 'ka', or 'STAGE' in table 'IN'.", vbCritical
Resume CleanExit
End Sub

Public Sub FormatTableColumnByKA( _
    ByVal tableName As String, _
    Optional ByVal formatColumnName As String = "STAGE", _
    Optional ByVal valueColumnName As String = "ka" _
)
    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope
    
    Dim tbl As ListObject
    Dim formatRng As Range
    Dim valueRng As Range
    Dim r As Long
    Dim kaValue As Variant
    Dim styleName As String
    
    On Error GoTo EH
    
    Set appGuard = b_AppState.BeginFastMode("FormatTableColumnByKA")
    Set logScope = Log_Begin("FormatTableColumnByKA: " & tableName)
    
    Set tbl = getTable(tableName)
    If tbl Is Nothing Then Err.Raise vbObjectError + 5201, , "Tabelle nicht gefunden: " & tableName
    If tbl.DataBodyRange Is Nothing Then Exit Sub
    
    Set formatRng = tbl.ListColumns(formatColumnName).DataBodyRange
    Set valueRng = tbl.ListColumns(valueColumnName).DataBodyRange
    
    For r = 1 To valueRng.Rows.count
        kaValue = valueRng.Cells(r, 1).value
        styleName = vbNullString
        
        Select Case CLng(val(kaValue))
            Case 2
                styleName = "Eingabe"
            Case 1
                styleName = "Defaultwert"
            Case 0
                styleName = "Berechnung"
            Case 5
                styleName = "Preset"
        End Select
        
        If Len(styleName) > 0 Then
            formatRng.Cells(r, 1).style = styleName
        End If
    Next r
    
    Log_Info "Tabellenformatierung", tableName & "." & formatColumnName & " nach " & valueColumnName & " formatiert."
    Exit Sub

EH:
    Log_Warn "Tabellenformatierung", tableName & ": " & Err.Description
    MsgBox "Formatierung konnte nicht angewendet werden:" & vbCrLf & _
           tableName & vbCrLf & vbCrLf & _
           Err.Description, vbExclamation
End Sub

Public Sub FormatINStageByKA(Optional ByVal dryRun As Boolean = False)
    If dryRun Then
        Log_Info "FormatINStageByKA", "Would update STAGE cell formatting."
    Else
        FormatTableColumnByKA tableName:="IN", _
                          formatColumnName:="STAGE", _
                          valueColumnName:="ka"
        Log_Info "FormatINStageByKA", "STAGE cell formatting updated."
    End If
End Sub

