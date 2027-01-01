

Function GetHeadersAsRange(ByVal table_name As String, Optional ByVal row_offset As Integer = 0, Optional ByVal after As String = "PRESETS>") As Range
    Dim tbl As ListObject
    Dim hdr As Range
    Dim idxAfter As Long
    
    Set tbl = getTable(table_name)
    Set hdr = tbl.HeaderRowRange
    
    idxAfter = 0
    On Error Resume Next
    idxAfter = tbl.ListColumns(after).Index
    On Error GoTo 0
    
    If idxAfter <= 0 Then
        Err.Raise vbObjectError + 33001, "GetHeaders", "Column not found: '" & after & "' in table '" & table_name & "'"
    End If
    
    Set GetHeadersAsRange = hdr.Offset(row_offset, idxAfter).Resize(1, tbl.ListColumns.count - idxAfter)
End Function


Public Function GetCustomProfileHeaders( _
    ByVal tableName As String, _
    ByVal customRangeName As String _
) As Range

    Dim tbl As ListObject
    Dim customHeaders As Range
    Dim overlap As Range

    Set tbl = getTable(tableName)

    If tbl Is Nothing Then
        Err.Raise vbObjectError + 2110, _
            "GetCustomProfileHeaders", _
            "Table not found: " & tableName
    End If
    
    Set customHeaders = SafeNameRange(customRangeName, tbl.Parent)
    
    If customHeaders Is Nothing Then
        Err.Raise vbObjectError + 2111, _
            "GetCustomProfileHeaders", _
            "Cannot resolve named range: " & customRangeName
    End If
    
    If Not customHeaders.Parent Is tbl.Parent Then
        Err.Raise vbObjectError + 2112, _
            "GetCustomProfileHeaders", _
            customRangeName & " is on the wrong worksheet."
    End If
    
    Set overlap = Application.Intersect( _
        customHeaders, tbl.HeaderRowRange)

    If overlap Is Nothing Then
        Err.Raise vbObjectError + 2113, _
            "GetCustomProfileHeaders", _
            customRangeName & " does not reference table headers."
    End If

    If overlap.Cells.CountLarge <> _
        customHeaders.Cells.CountLarge Then

        Err.Raise vbObjectError + 2114, _
            "GetCustomProfileHeaders", _
            customRangeName & " extends beyond the table headers."

    End If

    Set GetCustomProfileHeaders = customHeaders

End Function

Public Function ResolveCustomProfileColumns( _
    ByVal tableName As String, _
    ByVal customRangeName As String, _
    ByVal profileNames As Collection _
) As Collection

    Dim result As New Collection
    Dim tbl As ListObject
    Dim customHeaders As Range
    Dim profileCol As ListColumn
    Dim headerCell As Range
    Dim profileName As Variant

    Set ResolveCustomProfileColumns = result

    If profileNames.count = 0 Then Exit Function

    Set tbl = getTable(tableName)
    Set customHeaders = GetCustomProfileHeaders( _
        tableName, customRangeName)
        
    For Each profileName In profileNames

        Set profileCol = Nothing

        ' Resolve profile name to actual table column
        If Not TryGetTableColumn(tbl, _
            CStr(profileName), profileCol) Then

            Err.Raise vbObjectError + 2120, _
                "ResolveCustomProfileColumns", _
                "Profile not found in " & tableName & _
                ": " & CStr(profileName)

        End If

        Set headerCell = tbl.HeaderRowRange.Cells( _
            1, profileCol.Index)

        ' Export only custom columns
        If Not Application.Intersect( _
            headerCell, customHeaders) Is Nothing Then

            result.Add profileCol.name

            Log_Info tableName, _
                "Custom profile selected: " & profileCol.name

        End If

    Next profileName

End Function

' Return the column header in tableName where
' row rowIdx has value = x.
Public Function PresetColNameByRowIndex( _
    ByVal tableName As String, _
    ByVal rowIdx As Long, _
    ByVal x As Variant _
) As String

    Dim lo As ListObject
    Dim lc As ListColumn
    Dim v As Variant
    
    Set lo = getTable(tableName)
    
    If rowIdx < 1 Or rowIdx > lo.ListRows.count Then Exit Function
    
    For Each lc In lo.ListColumns
        v = lc.DataBodyRange.Cells(rowIdx, 1).Value2
        If StrComp(Trim$(CStr(v)), Trim$(CStr(x)), vbTextCompare) = 0 Then
            PresetColNameByRowIndex = lc.name
            Exit Function
        End If
    Next lc
End Function



Function GetVariantHeaders(Optional ByVal include_default As Boolean = False) As Variant
    Dim tableIN As ListObject
    Dim i As Integer
    Dim startColumn As Integer
    Dim colCount As Integer
    Dim result() As String

    On Error GoTo ErrHandler

    Set tableIN = getTable("IN")

    ' Suche nach "Default"-Spalte
    startColumn = 0
    For i = 1 To tableIN.ListColumns.count
        If tableIN.ListColumns(i).name = "Default" Then
            If include_default Then
                startColumn = i
            Else
                startColumn = i + 1
            End If
            Exit For
        End If
    Next i

    If startColumn = 0 Then
        GetVariantHeaders = Array("Spalte 'Default' fehlt")
        Exit Function
    End If

    colCount = tableIN.ListColumns.count - startColumn + 1
    
    ReDim result(0 To colCount - 1)
    For i = 0 To colCount - 1
        result(i) = tableIN.ListColumns(startColumn + i).name
    Next i
    
    GetVariantHeaders = result
    Exit Function

ErrHandler:
    GetVariantHeaders = Array("Keine Varianten gefunden...")
End Function


Public Function TryGetTableColumn(ByVal table As ListObject, ByVal columnName As String, ByRef result As ListColumn) As Boolean
    Set result = Nothing
    On Error Resume Next
    Set result = table.ListColumns(columnName)
    On Error GoTo 0
    TryGetTableColumn = Not result Is Nothing
End Function


Public Function EnsureColumn(ByVal lo As ListObject, ByVal colName As String) As ListColumn
    Dim lc As ListColumn, lastColIndex As Long
    If TryGetTableColumn(lo, colName, lc) Then
        Set EnsureColumn = lc
        Exit Function
    End If

    ' IMPORTANT: CANT just use "lo.add" cause that crashes the IN Table
    lastColIndex = lo.ListColumns.count + 1
    lo.Resize lo.Range.Resize(lo.ListRows.count + 1, lastColIndex)
    lo.HeaderRowRange.Cells(1, lastColIndex).value = colName
    Set lc = lo.ListColumns(colName)
    
    Set EnsureColumn = lc

End Function


Public Function FindFirstEmptyTableColumn(ByVal table As ListObject, ByVal startIndex As Long, ByVal endIndex As Long) As ListColumn
    Dim i As Long
    If startIndex < 1 Or endIndex > table.ListColumns.count Or startIndex > endIndex Then Err.Raise vbObjectError + 33002, "FindFirstEmptyTableColumn", "Invalid column range: " & startIndex & ".." & endIndex
    If table.DataBodyRange Is Nothing Then
        Set FindFirstEmptyTableColumn = table.ListColumns(startIndex)
        Exit Function
    End If
    For i = startIndex To endIndex
        If Application.CountA(table.ListColumns(i).DataBodyRange) = 0 Then
            Set FindFirstEmptyTableColumn = table.ListColumns(i)
            Exit Function
        End If
    Next i
End Function


Sub formatMe(tableName As String, rangeName As String)
    ' Idea for constant formatting of cells when adding/removing colums/rows
    With Worksheets(tableName).Range(rangeName)
     .HorizontalAlignment = xlHAlignDistributed
     .AddIndent = True
     .Font.FontStyle = "Italic"
     .NumberFormat = "General"
     .Interior.color = RGB(128, 100, 250)
    End With
End Sub


Function TableLookup(sheetName As String, tableName As String, lookupValue As Variant, lookupColumnName As Variant, returnColumnName As Variant) As Variant
    Dim tbl As ListObject
    Dim lookupCol As ListColumn, returnCol As ListColumn
    Dim i As Long
    
    On Error GoTo ErrorHandler

    Set tbl = getTable(tableName)
    
    Set lookupCol = tbl.ListColumns(lookupColumnName)
    Set returnCol = tbl.ListColumns(returnColumnName)
    
    ' Loop through the lookup column
    For i = 1 To lookupCol.DataBodyRange.Rows.count
        If lookupCol.DataBodyRange.Cells(i, 1).value = lookupValue Then
            TableLookup = returnCol.DataBodyRange.Cells(i, 1).value
            Exit Function
        End If
    Next i

    ' If not found
    TableLookup = CVErr(xlErrNA)
    Exit Function

ErrorHandler:
    TableLookup = CVErr(xlErrValue)
End Function


Sub ResetTableFilters(table As ListObject)
    Dim i As Long
        ' 2) Try fast path: table ShowAllData
    On Error Resume Next
    table.AutoFilter.ShowAllData
    If Err.Number <> 0 Then
        Err.Clear
        ' 3) Fallback: clear each field explicitly (works with slicers, zero-row cases, etc.)
        For i = 1 To lo.Range.Columns.count
            table.Range.AutoFilter Field:=i
        Next i
    End If
    On Error GoTo 0
    ' (Optional) also clear sorts
    On Error Resume Next
    table.Sort.SortFields.Clear
    On Error GoTo 0
End Sub

Function BuildVarNameValueDict(dataRange As Range, valueFieldName As String) As Object
    Dim dict As Object: Set dict = CreateObject("Scripting.Dictionary")
    Dim headers As Range
    Dim varNameCol As Long, valueCol As Long, kaCol As Long
    Dim i As Long
    Dim varName As String, value As Variant, kaVal As Variant

    ' Erste Zeile = Header
    Set headers = dataRange.Rows(1)

    ' Spaltenpositionen ermitteln
    On Error Resume Next
    varNameCol = Application.Match("var_name", headers, 0)
    valueCol = Application.Match(valueFieldName, headers, 0)
    kaCol = Application.Match("ka", headers, 0)
    On Error GoTo 0

    If varNameCol = 0 Or valueCol = 0 Or kaCol = 0 Then
        MsgBox "Spalten 'var_name', 'ka' oder '" & valueFieldName & "' nicht gefunden.", vbCritical
        Set BuildVarNameValueDict = Nothing
        Exit Function
    End If

    ' Datenzeilen durchlaufen
    For i = 2 To dataRange.Rows.count
        kaVal = Trim(CStr(dataRange.Cells(i, kaCol).value))
        If kaVal = "2" Then
            varName = Trim(CStr(dataRange.Cells(i, varNameCol).value))
            value = dataRange.Cells(i, valueCol).value
            If Len(varName) > 0 Then
                dict(varName) = value
            End If
        End If
    Next i

    Set BuildVarNameValueDict = dict
End Function

' Builds var_name -> row index (1-based within DataBodyRange)
Public Function DictVarNameToRowIndex( _
    ByVal lo As ListObject, _
    ByVal keyColumnName As String) As Object

    Dim dict As Object
    Set dict = CreateObject("Scripting.Dictionary")
    dict.CompareMode = vbTextCompare

    If lo Is Nothing Then Set DictVarNameToRowIndex = dict: Exit Function
    If lo.DataBodyRange Is Nothing Then Set DictVarNameToRowIndex = dict: Exit Function

    Dim keyIdx As Long
    keyIdx = lo.ListColumns(keyColumnName).Index

    Dim arr As Variant
    arr = lo.DataBodyRange.Value2

    Dim r As Long, k As Variant
    For r = 1 To UBound(arr, 1)
        k = arr(r, keyIdx)
        If Len(k) > 0 Then
            If Not dict.Exists(k) Then dict.Add k, r
        End If
    Next r

    Set DictVarNameToRowIndex = dict
End Function

'Returns a Scripting.Dictionary built from a ListObject
'Keys and values are read row-wise from the specified columns
Public Function DictFromTable( _
    ByVal lo As ListObject, _
    ByVal keyColumnName As String, _
    ByVal valueColumnName As String) As Object

    Dim dict As Object
    Set dict = CreateObject("Scripting.Dictionary")
    dict.CompareMode = vbTextCompare

    If lo Is Nothing Then Set DictFromTable = dict: Exit Function
    If lo.DataBodyRange Is Nothing Then Set DictFromTable = dict: Exit Function

    Dim keyIdx As Long, valIdx As Long
    keyIdx = lo.ListColumns(keyColumnName).Index
    valIdx = lo.ListColumns(valueColumnName).Index

    Dim arr As Variant
    arr = lo.DataBodyRange.Value2

    Dim r As Long, k As Variant
    For r = 1 To UBound(arr, 1)
        k = arr(r, keyIdx)
        If Not dict.Exists(k) Then
            dict.Add k, arr(r, valIdx)
        End If
    Next r

    Set DictFromTable = dict
End Function

Public Function getTable(ByVal table_name As String) As ListObject
    Dim ws As Worksheet
    Set getTable = Nothing
    For Each ws In ThisWorkbook.Worksheets
        On Error Resume Next
        Set getTable = ws.ListObjects(table_name)
        On Error GoTo 0
        If Not getTable Is Nothing Then Exit For
    Next ws
    If getTable Is Nothing Then Err.Raise vbObjectError + 31001, "getTable", "table name not found: " & table_name
End Function




Public Function FindProfileSourceColumn( _
    ByVal ws As Worksheet, _
    ByVal profileName As String _
) As Long

    Dim c As Long
    Dim v As Variant

    For c = 1 To ws.Cells(1, ws.Columns.count).End(xlToLeft).Column

        v = ws.Cells(1, c).Value2

        If Not IsError(v) Then
            If StrComp(CStr(v), profileName, vbTextCompare) = 0 Then

                If FindProfileSourceColumn <> 0 Then
                    Err.Raise vbObjectError + 2141, _
                        "FindProfileSourceColumn", _
                        "Duplicate profile: " & profileName
                End If

                FindProfileSourceColumn = c

            End If
        End If

    Next c

End Function

Public Function ProfileDataMatches( _
    ByVal sourceRange As Range, _
    ByVal targetRange As Range _
) As Boolean

    Dim a As Variant, b As Variant
    Dim i As Long, n As Long

    n = sourceRange.Rows.count

    If n <> targetRange.Rows.count Then Exit Function
    If Application.count(sourceRange) <> n Then Exit Function
    If Application.count(targetRange) <> n Then Exit Function

    a = sourceRange.Value2
    b = targetRange.Value2

    If n = 1 Then
        ProfileDataMatches = (a = b)
        Exit Function
    End If

    For i = 1 To n
        If a(i, 1) <> b(i, 1) Then Exit Function
    Next i

    ProfileDataMatches = True

End Function


Public Sub PurgeCustomProfiles( _
    ByVal tableName As String, _
    ByVal customRangeName As String, _
    ByVal defaultNamePrefix As String _
)

    Dim tbl As ListObject
    Dim customHeaders As Range
    Dim cell As Range
    Dim lc As ListColumn
    Dim i As Long

    Set tbl = getTable(tableName)
    Set customHeaders = GetCustomProfileHeaders( _
        tableName, customRangeName)

    i = 0

    For Each cell In customHeaders.Cells

        i = i + 1

        Set lc = tbl.ListColumns( _
            cell.Column - tbl.HeaderRowRange.Column + 1)

        ' Clear profile data
        If Not lc.DataBodyRange Is Nothing Then
            lc.DataBodyRange.ClearContents
        End If

        ' Restore default profile name
        lc.name = defaultNamePrefix & i

    Next cell

    Log_Info tableName, _
        i & " Custom-Profile zurückgesetzt."

End Sub

