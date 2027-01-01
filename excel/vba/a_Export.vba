
Public Sub ExportSelectedScenarios()
    Dim selectedCols As Collection

    Set selectedCols = SelectScenarios( _
        dialogTitle:="Varianten exportieren")

    If selectedCols Is Nothing Then Exit Sub

    ExportProject selectedCols
End Sub


Sub exportAllScenarios()
    Call ExportProject(ArrayToCollection(GetVariantHeaders(include_default = True)), vbNullString)
End Sub

Public Sub ExportProject( _
    Optional selectedCols As Collection, _
    Optional ByVal exportPath As String = vbNullString, _
    Optional exportFormatting As Boolean = False _
)

    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope

    Dim specs As Collection
    Dim specIN As Object
    Dim specOUT As Object
    Dim specWeather As Object
    Dim colsIN As Collection
    Dim colsOUT As Collection
    Dim selectedPath As Variant

    On Error GoTo EH

    Set appGuard = b_AppState.BeginFastMode("ExportProject")
    Set logScope = Log_Begin("ExportProject")

    Set specs = New Collection

    ' === IN Table Spec ===

    Set specIN = CreateObject("Scripting.Dictionary")

    specIN.Add "SheetName", "IN"
    specIN.Add "TableName", "IN"
    specIN.Add "BaseCols", GetINBaseCols()

    If selectedCols Is Nothing Then
        Set colsIN = New Collection
        colsIN.Add "STAGE"
    Else
        Set colsIN = selectedCols
    End If

    specIN.Add "SelectedCols", colsIN
    specs.Add specIN

    ' === OUT Table Spec ===

    Set specOUT = CreateObject("Scripting.Dictionary")

    specOUT.Add "SheetName", "OUT"
    specOUT.Add "TableName", "OUT"
    specOUT.Add "BaseCols", GetOUTBaseCols()

    If selectedCols Is Nothing Then
        Set colsOUT = New Collection
        colsOUT.Add "Live"
    Else
        Set colsOUT = selectedCols
    End If

    specOUT.Add "SelectedCols", colsOUT
    specs.Add specOUT

    ' === Custom PV Profiles ===

    Call AddProfileExportSpec( _
        specs, colsIN, _
        tableName:="pv_profiles", _
        customRangeName:="custom_profiles_pv_profiles", _
        exportSheetName:="PV-Import", _
        profileVarName:="PV_profile_name", _
        activeVarName:="PV_mode_is_simple", _
        activeValue:=False)

    ' === Custom Signals ===

    Call AddProfileExportSpec( _
        specs, colsIN, _
        tableName:="Signals", _
        customRangeName:="custom_profiles_signals", _
        exportSheetName:="Signals", _
        profileVarName:="FLEX_signal_name", _
        activeVarName:="FLEX_is_used", _
        activeValue:=True)

    ' === Weather ===

    Set specWeather = getSpecWeather()
    specs.Add specWeather

    ' === Export Path ===

    If exportPath = vbNullString Then

        selectedPath = Application.GetSaveAsFilename( _
            ThisWorkbook.Path & ".xlsx", _
            "Excel Files (*.xlsx), *.xlsx")

        If VarType(selectedPath) = vbBoolean Then Exit Sub

        exportPath = CStr(selectedPath)

    End If

    ' === Export ===

    Call ExportMultipleTablesToSingleWorkbook( _
        specs, exportPath, _
        exportType:="excel_project_export", _
        includeMeta:=True, _
        copyFormatting:=exportFormatting)

    Exit Sub

EH:
    Log_Error "ExportProject", Err.Description

End Sub

Sub Export_Schema()
    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope

    Set appGuard = b_AppState.BeginFastMode("Export_Schema")
    Set logScope = Log_Begin("Export_Schema")
    Dim specs As Collection
    Set specs = New Collection

    ' === IN Table Spec ===
    Dim specIN As Object
    Set specIN = CreateObject("Scripting.Dictionary")
    specIN.Add "SheetName", "IN"
    specIN.Add "TableName", "IN"
    specIN.Add "BaseCols", GetSCHEMABaseCols()
    specs.Add specIN

    ' === OUT Table Spec ===
    Dim specOUT As Object
    Set specOUT = CreateObject("Scripting.Dictionary")
    specOUT.Add "SheetName", "OUT"
    specOUT.Add "TableName", "OUT"
    specOUT.Add "BaseCols", GetSCHEMABaseCols()
    specs.Add specOUT
    
    ' === CHART data Specs ===
    Dim specCHART As Object
    Set specCHART = CreateObject("Scripting.Dictionary")
    specCHART.Add "SheetName", "CHART_metadata"
    specCHART.Add "TableName", "chart_metadata"
    specs.Add specCHART
    
    ' === CHART type Specs ===
    Dim specCHARTTYPES As Object
    Set specCHARTTYPES = CreateObject("Scripting.Dictionary")
    specCHARTTYPES.Add "SheetName", "CHART_types"
    specCHARTTYPES.Add "TableName", "chart_types"
    specs.Add specCHARTTYPES
    
    ' === SIM Table Spec (transposed) ===
    ' Exports as:
    '   Column Name | Formula
    ' where Formula is read from the first data row of each SIM column.
    Dim specSIM As Object
    Set specSIM = CreateObject("Scripting.Dictionary")
    specSIM.Add "SheetName", "SIM2"
    specSIM.Add "TableName", "SIM"
    specSIM.Add "Transpose", True
    specs.Add specSIM
    
    ' === LCA Component Table Spec ===
    Dim specLCA As Object
    Set specLCA = CreateObject("Scripting.Dictionary")
    specLCA.Add "SheetName", "LCA_Komponenten"
    specLCA.Add "TableName", "LCA_component_catalogue"
    specs.Add specLCA

    ' === Preset tables ===
    Dim presetWS As Worksheet
    Dim presetTbl As ListObject
    Dim specPreset As Object
    For Each presetWS In ThisWorkbook.Worksheets
        For Each presetTbl In presetWS.ListObjects

            If StrComp(Left$(presetTbl.name, 8), _
                       "Presets_", _
                       vbTextCompare) = 0 Then

                Set specPreset = CreateObject("Scripting.Dictionary")
                specPreset.Add "TableName", presetTbl.name
                specs.Add specPreset
            End If
        Next presetTbl
    Next presetWS




    ' === Export ===
    Dim exportPathStub As String
    Dim exportPath As String
    exportPath = vbNullString
    exportPathStub = ThisWorkbook.Path & "\..\..\data\exports\schema_" & _
                     CStr(ThisWorkbook.names("version").RefersToRange.value)

    Dim selectedPath As Variant

    selectedPath = Application.GetSaveAsFilename( _
        exportPathStub & ".xlsx", _
        "Excel Files (*.xlsx), *.xlsx")
    
    If VarType(selectedPath) = vbBoolean Then
        Log_Info "Export Schema", "File Dialog cancelled, exiting."
        Exit Sub
    End If
    
    exportPath = CStr(selectedPath)
    
    Call ExportMultipleTablesToSingleWorkbook(specs, exportPath, "excel_schema_export", True)
    
    Log_Info "Successfully exportet schema:", exportPath
    
End Sub


Sub test_export_tsd()
    Call Export_Timestep_Data
End Sub

Public Sub Export_Timestep_Data( _
    Optional ByVal exportPath As String = vbNullString, _
    Optional ByVal selectedSimCols As Collection = Nothing)
    
    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope
    Set appGuard = b_AppState.BeginFastMode("Export_Timestep_Data")
    Set logScope = Log_Begin("Export_Timestep_Data")
    
    Dim specs As Collection
    Set specs = New Collection

    ' IN: only current scenario column (STAGE)
    Dim specIN As Object, colsIN As Collection
    Set specIN = CreateObject("Scripting.Dictionary")
    specIN.Add "SheetName", "IN"
    specIN.Add "TableName", "IN"
    specIN.Add "BaseCols", GetINBaseCols()
    Set colsIN = New Collection
    colsIN.Add "STAGE"
    specIN.Add "SelectedCols", colsIN
    specs.Add specIN

    ' OUT: only current scenario column (Live)
    Dim specOUT As Object, colsOUT As Collection
    Set specOUT = CreateObject("Scripting.Dictionary")
    specOUT.Add "SheetName", "OUT"
    specOUT.Add "TableName", "OUT"
    specOUT.Add "BaseCols", GetOUTBaseCols()
    Set colsOUT = New Collection
    colsOUT.Add "Live"
    specOUT.Add "SelectedCols", colsOUT
    specs.Add specOUT

    ' SIM: full timestep table (optionally limited by named range export_sim_cols)
    Dim specSIM As Object
    Set specSIM = CreateObject("Scripting.Dictionary")
    specSIM.Add "SheetName", "SIM2"
    specSIM.Add "TableName", "SIM"
    
    Dim colsSIM As Collection
    If selectedSimCols Is Nothing Then
        Set colsSIM = GetSIMExportCols()
    Else
        Set colsSIM = selectedSimCols
    End If
    
    If colsSIM.count = 0 Then
        Log_Error "Export_Timestep_Data", "Keine SIM-Spalten ausgewählt."
    End If
    
    specSIM.Add "SelectedCols", colsSIM
    specs.Add specSIM
    
    If exportPath = vbNullString Then
        exportPath = Application.GetSaveAsFilename( _
        "export_timestep.xlsx", _
        "Excel Files (*.xlsx), *.xlsx")
    End If
    If VarType(exportPath) = Bool Then Exit Sub
    Call ExportMultipleTablesToSingleWorkbook(specs, exportPath, "excel_timestep_export", True)
End Sub



Public Function getSpecWeather() As Object
    ' === Weather Table Spec ===
    Dim colsWeather As Collection
    Dim weatherDict As Object
    Dim weathercolName As Variant
    Dim Weatherindex As Variant

    Set getSpecWeather = CreateObject("Scripting.Dictionary")
    
    getSpecWeather.Add "SheetName", "Wetter"
    
    Set weatherDict = CreateObject("Scripting.Dictionary")

    Weatherindex = TableLookup("IN", "IN", "weather_index", "var_name", "STAGE")
    If Not IsError(Weatherindex) Then
        If Len(Weatherindex) > 0 Then
            If Not weatherDict.Exists(Weatherindex) Then
                weatherDict.Add Weatherindex, True
            End If
        End If
    End If

    
    Set colsWeather = New Collection
    colsWeather.Add "Horizontalstrahlung"
    colsWeather.Add "Oststrahlung"
    colsWeather.Add "Südstrahlung"
    colsWeather.Add "Weststrahlung"
    colsWeather.Add "Nordstrahlung"
    colsWeather.Add "Außentemperatur"
    colsWeather.Add "Rel. Feuchte"
    
    getSpecWeather.Add "TableName", "Weather" & Weatherindex
    getSpecWeather.Add "SelectedCols", colsWeather
End Function


'=========================================================
' ExportMultipleTablesToSingleWorkbook
' - Default mode: exports selected/base columns as normal table (headers in row 1, data below)
' - Transpose mode (for SIM): exports columns as rows:
'       Column Name | Formula
'   where Formula is taken from the FIRST data row of that column.
'=========================================================
Sub ExportMultipleTablesToSingleWorkbook( _
    ByRef exportSpecs As Collection, _
    ByVal exportPath As String, _
    Optional ByVal exportType As String = "excel_project_export", _
    Optional ByVal includeMeta As Boolean = True, _
    Optional ByVal copyFormatting As Boolean = False _
)
    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope

    Set appGuard = b_AppState.BeginStatusScope("ExportMultipleTablesToSingleWorkbook")
    Set logScope = Log_Begin("ExportMultipleTablesToSingleWorkbook")
        
    Dim exportWB As Workbook
    Dim spec As Variant
    Dim tbl As ListObject
    Dim exportCols As Collection
    Dim exportWS As Worksheet
    Dim exportSheetName As String
    Dim rCount As Long, i As Long
    
    Dim doTranspose As Boolean
    Dim c As Long
    Dim colObj As ListColumn
    
    Dim srcRange As Range
    Dim dstRange As Range
    Dim sourceRow As Long
    


    ' === Validate export specifications ===
    
    For Each spec In exportSpecs
    
        Set tbl = getTable(CStr(spec("TableName")))
    
        If tbl Is Nothing Then
            Err.Raise vbObjectError + 2132, _
                "ExportMultipleTablesToSingleWorkbook", _
                "Export table not found: " & _
                CStr(spec("TableName"))
        End If
    
        doTranspose = False
    
        If spec.Exists("Transpose") Then
            doTranspose = CBool(spec("Transpose"))
        End If
    
        If Not doTranspose Then
            Set exportCols = ResolveExportColumns(tbl, spec)
        End If
    
    Next spec

    Set exportWB = Workbooks.Add(xlWBATWorksheet)

    If includeMeta Then
        Dim metaWS As Worksheet
        Set metaWS = exportWB.Sheets.Add(after:=exportWB.Sheets(exportWB.Sheets.count))
        metaWS.name = "META"
        
        metaWS.Cells(1, 1).value = "key"
        metaWS.Cells(1, 2).value = "value"
        
        metaWS.Cells(2, 1).value = "export_type"
        metaWS.Cells(2, 2).value = exportType
        
        metaWS.Cells(3, 1).value = "export_origin"
        metaWS.Cells(3, 2).value = "vba"
        
        metaWS.Cells(4, 1).value = "tool_version"
        metaWS.Cells(4, 2).value = CStr(ThisWorkbook.names("tool_version").RefersToRange.value)
        
        metaWS.Cells(5, 1).value = "input_version_number"
        metaWS.Cells(5, 2).value = CStr(ThisWorkbook.names("input_version_number").RefersToRange.value)
        
        metaWS.Cells(6, 1).value = "created_at"
        metaWS.Cells(6, 2).value = Format$(Now, "yyyy-mm-dd hh:nn:ss")
    End If

    For Each spec In exportSpecs
    
        Set tbl = getTable(CStr(spec("TableName")))
        
        If spec.Exists("SheetName") Then
            exportSheetName = CStr(spec("SheetName"))
        Else
            exportSheetName = tbl.name
            ' Remove "Presets_"
            If StrComp(Left$(exportSheetName, 8), "Presets_", vbTextCompare) = 0 Then _
                exportSheetName = Mid$(exportSheetName, 9)
            ' Remove "_table"
            If StrComp(Right$(exportSheetName, 6), "_table", vbTextCompare) = 0 Then _
                exportSheetName = Left$(exportSheetName, Len(exportSheetName) - 6)
            ' total length <= 31
            exportSheetName = Left$(exportSheetName, 31)
        End If
        
        rCount = tbl.ListRows.count
        
        doTranspose = False
        If spec.Exists("Transpose") Then doTranspose = CBool(spec("Transpose"))
        
        Set exportWS = exportWB.Sheets.Add( _
            after:=exportWB.Sheets(exportWB.Sheets.count))
        
        exportWS.name = exportSheetName

        If doTranspose Then
            exportWS.Cells(1, 1).value = "var_name"
            exportWS.Cells(1, 2).value = "Domain"
            exportWS.Cells(1, 3).value = "Measure"
            exportWS.Cells(1, 4).value = "Unit"
            exportWS.Cells(1, 5).value = "Formula"

            c = 0
            For Each colObj In tbl.ListColumns
                c = c + 1
                exportWS.Cells(c + 1, 1).value = colObj.name
                exportWS.Cells(c + 1, 2).value = colObj.Range.Cells(1, 1).Offset(-22, 0).MergeArea.Cells(1, 1).value
                exportWS.Cells(c + 1, 3).value = colObj.Range.Cells(1, 1).Offset(-21, 0).MergeArea.Cells(1, 1).value
                exportWS.Cells(c + 1, 4).value = colObj.Range.Cells(1, 1).Offset(-1, 0).MergeArea.Cells(1, 1).value
                exportWS.Cells(c + 1, 5).Value2 = "'" & CStr(colObj.DataBodyRange.Cells(1, 1).Formula)
            Next colObj

        Else
            
            Set exportCols = ResolveExportColumns(tbl, spec)
            
            If copyFormatting Then
            
                For i = 1 To exportCols.count
            
                    Set srcRange = _
                        exportCols(i).Range.Cells(1, 1).Resize(rCount + 1, 1)
            
                    Set dstRange = _
                        exportWS.Cells(1, i).Resize(rCount + 1, 1)
            
                    srcRange.Copy
                    dstRange.PasteSpecial Paste:=xlPasteValuesAndNumberFormats
                    dstRange.PasteSpecial Paste:=xlPasteColumnWidths
                    ' Replace copied formulas with their values
                    dstRange.Value2 = dstRange.Value2
            
                Next i
            
                Application.CutCopyMode = False
            
                ' Copy row heights
                For sourceRow = 1 To rCount + 1
                    exportWS.Rows(sourceRow).RowHeight = _
                        tbl.Range.Rows(sourceRow).RowHeight
                Next sourceRow
            
            Else
            
                For i = 1 To exportCols.count
            
                    exportWS.Cells(1, i).Value2 = exportCols(i).name
            
                    If rCount > 0 Then
                        exportWS.Cells(2, i).Resize(rCount, 1).Value2 = _
                            exportCols(i).DataBodyRange.Value2
                    End If
            
                Next i
            
            End If
            
        End If
    Next spec


    exportWB.Sheets(1).Delete
    exportWB.SaveAs fileName:=exportPath, FileFormat:=xlOpenXMLWorkbook
    exportWB.Close SaveChanges:=False

    Log_Info "", "Export successful!"
End Sub


Public Function CollectReferencedProfiles( _
    ByVal scenarioCols As Collection, _
    ByVal profileVarName As String, _
    Optional ByVal activeVarName As String = "", _
    Optional ByVal activeValue As Boolean = True _
) As Collection

    Dim result As New Collection
    Dim uniqueNames As Object
    Dim scenario As Variant
    Dim rawValue As Variant
    Dim profileName As String
    Dim isActive As Boolean

    Set uniqueNames = CreateObject("Scripting.Dictionary")
    uniqueNames.CompareMode = vbTextCompare

    For Each scenario In scenarioCols

        ' Optional activation condition
        If Len(activeVarName) > 0 Then

            rawValue = TableLookup("IN", "IN", _
                activeVarName, "var_name", CStr(scenario))

            If Not TryParseProfileBoolean(rawValue, isActive) Then
                Err.Raise vbObjectError + 2101, _
                    "CollectReferencedProfiles", _
                    CStr(scenario) & ": Invalid value for " & _
                    activeVarName
            End If

            If isActive <> activeValue Then GoTo NextScenario

        End If

        ' Read referenced profile name
        rawValue = TableLookup("IN", "IN", _
            profileVarName, "var_name", CStr(scenario))

        If IsError(rawValue) Or IsNull(rawValue) _
            Or IsEmpty(rawValue) Then

            Err.Raise vbObjectError + 2102, _
                "CollectReferencedProfiles", _
                CStr(scenario) & ": Missing " & profileVarName

        End If

        profileName = CStr(rawValue)

        If Len(Trim$(profileName)) = 0 Then
            Err.Raise vbObjectError + 2103, _
                "CollectReferencedProfiles", _
                CStr(scenario) & ": Empty " & profileVarName
        End If

        ' Deduplicate profile references
        If Not uniqueNames.Exists(profileName) Then
            uniqueNames.Add profileName, True
            result.Add profileName
        End If

NextScenario:
    Next scenario

    Set CollectReferencedProfiles = result

End Function

Private Function TryParseProfileBoolean( _
    ByVal rawValue As Variant, _
    ByRef result As Boolean _
) As Boolean

    If IsError(rawValue) Or IsNull(rawValue) _
        Or IsEmpty(rawValue) Then Exit Function

    Select Case LCase$(Trim$(CStr(rawValue)))

        Case "true", "wahr", "1", "-1"
            result = True

        Case "false", "falsch", "0"
            result = False

        Case Else
            Exit Function

    End Select

    TryParseProfileBoolean = True

End Function

Public Sub AddProfileExportSpec( _
    ByVal specs As Collection, _
    ByVal scenarioCols As Collection, _
    ByVal tableName As String, _
    ByVal customRangeName As String, _
    ByVal exportSheetName As String, _
    ByVal profileVarName As String, _
    Optional ByVal activeVarName As String = "", _
    Optional ByVal activeValue As Boolean = True _
)

    Dim profileNames As Collection
    Dim customCols As Collection
    Dim spec As Object

    ' 1. Collect referenced profiles
    Set profileNames = CollectReferencedProfiles( _
        scenarioCols, _
        profileVarName, _
        activeVarName, _
        activeValue)

    ' 2. Resolve custom columns
    Set customCols = ResolveCustomProfileColumns( _
        tableName, customRangeName, profileNames)

    If customCols.count = 0 Then
        Log_Info tableName, _
            "No referenced custom profiles to export."
        Exit Sub
    End If

    ' 3. Create export specification
    Set spec = CreateObject("Scripting.Dictionary")

    spec.Add "SheetName", exportSheetName
    spec.Add "TableName", tableName
    spec.Add "SelectedCols", customCols

    specs.Add spec

End Sub

Private Function ResolveExportColumns( _
    ByVal tbl As ListObject, _
    ByVal spec As Object _
) As Collection

    Dim result As New Collection
    Dim uniqueNames As Object
    Dim selectedCols As Collection
    Dim colObj As ListColumn
    Dim colName As Variant

    Set uniqueNames = CreateObject("Scripting.Dictionary")
    uniqueNames.CompareMode = vbTextCompare

    ' Full table export only if no selection is specified
    If Not spec.Exists("BaseCols") And _
       Not spec.Exists("SelectedCols") Then

        For Each colObj In tbl.ListColumns
            result.Add colObj
        Next colObj

        Set ResolveExportColumns = result
        Exit Function

    End If

    ' Base columns
    If spec.Exists("BaseCols") Then

        For Each colName In spec("BaseCols")
            AddUniqueExportColumn tbl, CStr(colName), _
                result, uniqueNames
        Next colName

    End If

    ' Selected columns
    If spec.Exists("SelectedCols") Then

        Set selectedCols = spec("SelectedCols")

        If Not selectedCols Is Nothing Then

            For Each colName In selectedCols
                AddUniqueExportColumn tbl, CStr(colName), _
                    result, uniqueNames
            Next colName

        End If

    End If

    ' Never fall back to a full table export
    If result.count = 0 Then
        Err.Raise vbObjectError + 2130, _
            "ResolveExportColumns", _
            "Empty export column selection: " & tbl.name
    End If

    Set ResolveExportColumns = result

End Function

Private Sub AddUniqueExportColumn( _
    ByVal tbl As ListObject, _
    ByVal colName As String, _
    ByVal result As Collection, _
    ByVal uniqueNames As Object _
)

    Dim colObj As ListColumn

    If Not TryGetTableColumn(tbl, colName, colObj) Then

        Err.Raise vbObjectError + 2131, _
            "AddUniqueExportColumn", _
            "Export column not found: " & _
            tbl.name & "[" & colName & "]"

    End If

    If Not uniqueNames.Exists(colObj.name) Then
        uniqueNames.Add colObj.name, True
        result.Add colObj
    End If

End Sub

