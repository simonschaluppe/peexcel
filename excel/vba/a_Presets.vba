
Sub LoadPreset(preset_name As String, Optional silent = False, Optional ByRef success As Boolean = False)
    Dim found As Boolean, allTargetsFound As Boolean
    success = False
    allTargetsFound = True
    
    Dim tbl As ListObject
    Dim i As Long
    Dim rowPresetName As String
    Dim variableName As String
    Dim value As Variant
    Dim stageCell As Range
    
    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope

    Set appGuard = b_AppState.BeginStatusScope("LoadPreset")
    Set logScope = Log_Begin("LoadPreset", showIfEntries:=False)
    
    ' Set the worksheet and table
    Set tbl = getTable("presets") ' The table where the preset data is stored
    
    ' Loop through each row in the table to find matching preset names
    For i = 1 To tbl.ListRows.count
        ' Get the preset name in this row
        rowPresetName = tbl.DataBodyRange.Cells(i, tbl.ListColumns("Preset Name").Index).value
        
        ' If the preset name matches the argument
        If rowPresetName = preset_name Then
            found = True
            ' Get the variable name (the range reference) and the value
            variableName = tbl.DataBodyRange.Cells(i, tbl.ListColumns("Variable").Index).value
            value = tbl.DataBodyRange.Cells(i, tbl.ListColumns("Value").Index).value
            
            ' Look up the range for the variable name in the "IN" sheet
            Set stageCell = Nothing
            On Error Resume Next
            Set stageCell = ThisWorkbook.Sheets("IN").Range(variableName)
            On Error GoTo 0
            
            ' Call the function to write the value to the stageCell
            If Not stageCell Is Nothing Then
                Call WriteValToStageCellReference(stageCell, value)
            Else
                allTargetsFound = False
                Log_Warn "Variable nicht gefunden:", variableName
            End If
        End If
    Next i
    
    success = found And allTargetsFound
    If Not found Then Log_Error preset_name, "Preset nicht gefunden."
    
    If Not silent Then
        Log_Info "Preset geladen:", preset_name
    End If
End Sub

Sub testpreset()
    LoadPreset ("Aluminiumraffstore")
End Sub

Public Sub ApplyTabularPreset( _
    ByVal preset_table_name As String, _
    ByVal preset_name As String, _
    Optional ByVal name_is_dropdown_name As Boolean = False, _
    Optional ByRef success As Boolean = False _
)
    success = False
    Dim allTargetsFound As Boolean
    allTargetsFound = True
    
    Dim lo As ListObject
    Dim colVar As ListColumn
    Dim colMarker As ListColumn
    Dim colPreset As ListColumn
    
    Dim presetColName As String
    Dim dictVarToRow As Object
    Dim i As Long
    Dim r As Long
    
    Dim varName As String
    Dim v As Variant
    Dim stageCell As Range

    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope

    Set appGuard = b_AppState.BeginStatusScope("ApplyTabularPreset")
    Set logScope = Log_Begin("ApplyTabularPreset: " & preset_table_name, showIfEntries:=False)

    Set lo = getTable(preset_table_name)

    On Error Resume Next
    Set colVar = lo.ListColumns("var_name")
    Set colMarker = lo.ListColumns("PRESETS>")
    On Error GoTo 0
    
    If name_is_dropdown_name Then
        presetColName = PresetColNameByDropdownName(lo, colMarker, preset_name)
    Else
        presetColName = preset_name
    End If

    On Error Resume Next
    Set colPreset = lo.ListColumns(presetColName)
    On Error GoTo 0
    
    If colPreset Is Nothing Then
        Log_Error preset_name, "Preset nicht gefunden."
        GoTo CleanExit
    End If
    
    If colPreset.Index <= colMarker.Index Then
        Log_Error preset_name, "Preset wurde nicht rechts der Spalte 'PRESETS>' erkannt."
        GoTo CleanExit
    End If
    
    If lo.ListRows.count = 0 Then Exit Sub

    Set dictVarToRow = CreateObject("Scripting.Dictionary")
    dictVarToRow.CompareMode = 1 ' vbTextCompare
    
    For r = 1 To lo.ListRows.count
        varName = Trim$(CStr(colVar.DataBodyRange.Cells(r, 1).value))
        
        If Len(varName) > 0 Then
            Select Case LCase$(varName)
                Case "dropdown_name", "description", "unit"
                    ' reserved preset metadata rows: skip silently
                
                Case Else
                    If Not dictVarToRow.Exists(varName) Then
                        dictVarToRow.Add varName, r
                    End If
            End Select
        End If
    Next r

    For i = 0 To dictVarToRow.count - 1
        varName = dictVarToRow.Keys()(i)
        r = CLng(dictVarToRow.Items()(i))

        v = colPreset.DataBodyRange.Cells(r, 1).value
        If IsEmpty(v) Or Len(CStr(v)) = 0 Then GoTo NextVar

        Set stageCell = Nothing
        On Error Resume Next
        Set stageCell = ThisWorkbook.Worksheets("IN").Range(varName)
        On Error GoTo 0

        If Not stageCell Is Nothing Then
            Call WriteValToStageCellReference(stageCell, v)
        Else
            allTargetsFound = False
            Log_Warn varName, "Variablennamen nicht gefunden"
        End If

NextVar:
    Next i
CleanExit:
    If allTargetsFound Then
        RecordAppliedPreset preset_table_name, presetColName
        success = True
        Log_Info preset_name, "erfolgreich geladen!"
    Else
        Log_Error preset_name, "Nicht alle Zielvariablen gefunden."
    End If

End Sub



Sub test_tabular()
    ApplyTabularPreset "TYPES", "MFHo"

End Sub

Sub Create_scenario_from_EPC()
    LoadPreset ("EAW import")
    LoadPreset (Range("eaw_heating_system").text)
    LoadPreset (Range("eaw_cooling_system").text)
    CallSave
End Sub


' ============================================
' Preset dispatch
' ============================================

Public Sub ApplyPresetFromSource( _
    ByVal preset_source As String, _
    ByVal preset_name As String, _
    Optional ByVal name_is_dropdown_name As Boolean = True, _
    Optional ByVal silent As Boolean = False, _
    Optional ByRef success As Boolean = False)

    success = False
    preset_source = Trim$(preset_source)
    preset_name = Trim$(preset_name)
    If Len(preset_name) = 0 Then Exit Sub

    If PresetTableExists(preset_source) Then
        ApplyTabularPreset preset_source, preset_name, name_is_dropdown_name, success
    Else
        LoadPreset preset_name, silent, success
    End If
End Sub



Public Function PresetTableExists(ByVal tableName As String) As Boolean
    Dim tbl As ListObject
    
    On Error Resume Next
    Set tbl = getTable(tableName)
    PresetTableExists = Not tbl Is Nothing
    On Error GoTo 0
End Function

' ============================================
' Worksheet change handling
' ============================================

Public Sub HandlePresetSelectionChange( _
    ByVal ws As Worksheet, _
    ByVal target As Range, _
    ByVal presetSpecs As Variant, _
    Optional ByVal name_is_dropdown_name As Boolean = True, _
    Optional ByVal silent As Boolean = True _
)
    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope

    Set appGuard = b_AppState.BeginStatusScope("HandlePresetSelectionChange")
    Set logScope = Log_Begin("HandlePresetSelectionChange")
    

    Dim presetName As String
    Dim watchedName As String
    Dim presetSource As String
    Dim watchedRange As Range
    Dim spec As Variant

    On Error GoTo ErrHandler
    
    If target.CountLarge > 1 Then Exit Sub
    
    presetName = Trim$(CStr(target.value))
    
    Select Case LCase$(presetName)
        Case "", "Auswählen"
            Exit Sub
    End Select
        
    For Each spec In presetSpecs
        watchedName = CStr(spec(0))
        presetSource = CStr(spec(1))
        
        Set watchedRange = Nothing
        
        On Error Resume Next
        Set watchedRange = ws.Range(watchedName)
        On Error GoTo ErrHandler
        
        If Not watchedRange Is Nothing Then
            If Not Intersect(target, watchedRange) Is Nothing Then
                Application.enableEvents = False
                
                ApplyPresetFromSource _
                    preset_source:=presetSource, _
                    preset_name:=presetName, _
                    name_is_dropdown_name:=name_is_dropdown_name, _
                    silent:=silent
                
                Application.enableEvents = oldEvents
                Exit Sub
            End If
        End If
    Next spec
    
    Exit Sub

ErrHandler:
    Log_Error watchedName, Err.Description
End Sub


Function GetPresetList(ByVal tableHeaders As Range, _
                       Optional ByVal row_offset As Integer = 0, _
                       Optional ByVal after As String = "PRESETS>") As Variant

    Dim tbl As ListObject
    Dim hdr As Range
    Dim idxAfter As Long
    Dim rng As Range
    Dim rDrop As Long
    
    Set tbl = tableHeaders.ListObject
    Set hdr = tbl.HeaderRowRange
    
    idxAfter = 0
    On Error Resume Next
    idxAfter = tbl.ListColumns(after).Index
    On Error GoTo 0
    
    If idxAfter <= 0 Then
        Err.Raise vbObjectError + 33001, "GetPresetList", _
                  "Column not found: '" & after & "' in table '" & tbl.name & "'"
    End If
    
    rDrop = PresetDropdownRowIndex(tbl)
    
    If rDrop > 0 Then
        ' Prefer values from row var_name = dropdown_name
        Set rng = tbl.DataBodyRange.Cells(rDrop, idxAfter + 1).Resize(1, tbl.ListColumns.count - idxAfter)
    Else
        ' Fallback: use header names like before
        Set rng = hdr.Offset(row_offset, idxAfter).Resize(1, tbl.ListColumns.count - idxAfter)
    End If
    
    GetPresetList = Application.WorksheetFunction.Transpose(rng.value)
End Function

Private Function PresetDropdownRowIndex(ByVal lo As ListObject) As Long
    Dim colVar As ListColumn
    Dim r As Long
    Dim v As String
    
    On Error Resume Next
    Set colVar = lo.ListColumns("var_name")
    On Error GoTo 0
    
    If colVar Is Nothing Then Exit Function
    If lo.ListRows.count = 0 Then Exit Function
    
    For r = 1 To lo.ListRows.count
        v = Trim$(CStr(colVar.DataBodyRange.Cells(r, 1).Value2))
        If StrComp(v, "dropdown_name", vbTextCompare) = 0 Then
            PresetDropdownRowIndex = r
            Exit Function
        End If
    Next r
End Function


Public Function PresetColNameByDropdownName( _
    ByVal lo As ListObject, _
    ByVal colMarker As ListColumn, _
    ByVal dropdownName As String _
) As String

    Dim rDrop As Long
    Dim c As Long
    Dim v As String
    
    rDrop = PresetDropdownRowIndex(lo)
    
    If rDrop <= 0 Then
        Log_Error lo.name, "Spalte 'dropdown_name' nicht gefunden!"
        Exit Function
    End If
    
    For c = colMarker.Index + 1 To lo.ListColumns.count
        v = Trim$(CStr(lo.DataBodyRange.Cells(rDrop, c).Value2))
        
        If StrComp(v, Trim$(CStr(dropdownName)), vbTextCompare) = 0 Then
            PresetColNameByDropdownName = lo.ListColumns(c).name
            Exit Function
        End If
    Next c
End Function

Public Sub RecordAppliedPreset(ByVal presetTableName As String, ByVal presetName As String)
    Dim groupKey As String
    Dim recordName As String
    Dim rng As Range

    groupKey = PresetGroupKeyFromTableName(presetTableName)
    recordName = "preset_recorded_" & groupKey

    If Not TryGetINNamedRange(recordName, rng) Then
        Log_Warn "Preset record missing", recordName
        Exit Sub
    End If

    rng.value = presetName

    Log_Info "Preset recorded", recordName & " = " & presetName
End Sub

Private Function PresetGroupKeyFromTableName(ByVal presetTableName As String) As String
    Dim s As String

    s = presetTableName

    If LCase$(Left$(s, Len("Presets_"))) = LCase$("Presets_") Then
        s = Mid$(s, Len("Presets_") + 1)
    End If

    If LCase$(Right$(s, Len("_table"))) = LCase$("_table") Then
        s = Left$(s, Len(s) - Len("_table"))
    End If

    PresetGroupKeyFromTableName = s
End Function


Private Function PresetTableNameFromRecordName(ByVal recordName As String) As String
    Dim groupKey As String

    groupKey = Mid$(recordName, Len("preset_recorded_") + 1)

    PresetTableNameFromRecordName = "Presets_" & groupKey & "_table"
End Function

Public Sub ValidatePresetRecords(Optional ByVal purgeOnMismatch As Boolean = True)
    Dim nm As name
    Dim shortName As String
    Dim rngRecord As Range
    Dim presetName As String
    Dim presetTableName As String
    Dim ok As Boolean

    For Each nm In ThisWorkbook.names
        shortName = nm.name

        If Left$(shortName, Len("preset_recorded_")) = "preset_recorded_" Then
            Set rngRecord = Nothing

            On Error Resume Next
            Set rngRecord = nm.RefersToRange
            On Error GoTo 0

            If Not rngRecord Is Nothing Then
                presetName = Trim$(CStr(rngRecord.value))

                If Len(presetName) > 0 Then
                    presetTableName = PresetTableNameFromRecordName(shortName)

                    ok = PresetStillMatches(presetTableName, presetName)

                    If Not ok Then
                        Log_Warn "Preset no longer matches", shortName & " = " & presetName

                        If purgeOnMismatch Then
                            rngRecord.value = vbNullString
                            Log_Info "Preset record purged", shortName
                        End If
                    End If
                End If
            End If
        End If
    Next nm
End Sub

Private Function PresetStillMatches( _
    ByVal preset_table_name As String, _
    ByVal preset_col_name As String _
) As Boolean

    Dim lo As ListObject
    Dim colVar As ListColumn
    Dim colMarker As ListColumn
    Dim colPreset As ListColumn
    Dim dictVarToRow As Object
    Dim r As Long, i As Long
    Dim varName As String
    Dim expectedValue As Variant
    Dim stageCell As Range

    PresetStillMatches = True

    On Error GoTo EH

    Set lo = getTable(preset_table_name)
    Set colVar = lo.ListColumns("var_name")
    Set colMarker = lo.ListColumns("PRESETS>")
    Set colPreset = lo.ListColumns(preset_col_name)

    If colPreset.Index <= colMarker.Index Then
        Log_Warn preset_col_name, "Preset-Spalte liegt nicht rechts von 'PRESETS>'"
        PresetStillMatches = False
        Exit Function
    End If

    Set dictVarToRow = CreateObject("Scripting.Dictionary")
    dictVarToRow.CompareMode = 1 ' vbTextCompare

    For r = 1 To lo.ListRows.count
        varName = Trim$(CStr(colVar.DataBodyRange.Cells(r, 1).value))

        If Len(varName) > 0 Then
            Select Case LCase$(varName)
                Case "dropdown_name", "description", "unit"
                    ' skip metadata rows
                Case Else
                    If Not dictVarToRow.Exists(varName) Then
                        dictVarToRow.Add varName, r
                    End If
            End Select
        End If
    Next r

    For i = 0 To dictVarToRow.count - 1
        varName = dictVarToRow.Keys()(i)
        r = CLng(dictVarToRow.Items()(i))

        expectedValue = colPreset.DataBodyRange.Cells(r, 1).value

        ' same rule as ApplyTabularPreset: blank means not controlled
        If IsEmpty(expectedValue) Or Len(CStr(expectedValue)) = 0 Then GoTo NextVar

        Set stageCell = Nothing
        On Error Resume Next
        Set stageCell = ThisWorkbook.Worksheets("IN").Range(varName)
        On Error GoTo EH

        If stageCell Is Nothing Then
            Log_Warn varName, "Preset-Zielvariable nicht gefunden"
            PresetStillMatches = False
        ElseIf Not ValuesMatch(expectedValue, stageCell.value) Then
            Log_Warn varName, _
                "Preset-Wert weicht ab: erwartet=" & CStr(expectedValue) & _
                ", aktuell=" & CStr(stageCell.value)

            PresetStillMatches = False
        End If

NextVar:
    Next i

    Exit Function

EH:
    Log_Warn preset_table_name & " / " & preset_col_name, Err.Description
    PresetStillMatches = False
End Function
