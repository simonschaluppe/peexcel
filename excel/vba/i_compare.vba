

Public Sub CompareSelectedScenarios()

    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope

    Set appGuard = b_AppState.BeginFastMode("Varianten-Dialog")
    Set logScope = Log_Begin("CompareSelectedScenarios")
    
    Dim selectedCols As Collection

    Set selectedCols = SelectScenarios( _
        dialogTitle:="Varianten vergleichen")

    If selectedCols Is Nothing Then Exit Sub

    Call HighlightRowDifferencesInSelectedColumns(selectedCols)
   
End Sub

Sub HighlightRowDifferencesInSelectedColumns(selectedCols As Collection)
    Dim ws As Worksheet
    Dim tbl As ListObject
    Dim rowIdx As Long, colIdx As Long
    Dim valueMap As Object
    Dim values() As Variant
    Dim colName As String
    Dim cell As Range
    Dim dataRowCount As Long
    Dim tableRowOffset As Long
    Dim tableRowNum As Long
    Dim firstColVal As Variant
    Dim mismatchList() As Variant
    Dim mismatchCount As Long
    Dim mismatchRow() As Variant
    Dim mismatchRows As Collection  ' NEW

    Set ws = ThisWorkbook.Sheets("IN")
    Set tbl = ws.ListObjects("IN")
    Set valueMap = CreateObject("Scripting.Dictionary")
    Set mismatchKeys = New Collection ' NEW

    dataRowCount = tbl.ListRows.count
    tableRowOffset = 0
    mismatchCount = 0

    Application.screenUpdating = False
    
    ' Choose the column to filter by — here we use column 1 (adjust as needed)
    fColIndex = 2 ' in table's column order, not worksheet column number


    For rowIdx = tableRowOffset To dataRowCount
        valueMap.RemoveAll
        ReDim values(1 To selectedCols.count)

        tableRowNum = rowIdx - tableRowOffset + 1
        If tableRowNum > 0 And tableRowNum <= dataRowCount Then
        
            ' ?? Skip rows where KA = 0
            If tbl.ListColumns("KA").DataBodyRange.Cells(tableRowNum, 1).value = 0 Then
                GoTo SkipRow
            End If

            ' Werte sammeln + eindeutige Werte merken
            For colIdx = 1 To selectedCols.count
                colName = selectedCols(colIdx)
                Set cell = tbl.ListColumns(colName).DataBodyRange.Cells(tableRowNum, 1)
                values(colIdx) = cell.value
                valueMap(cell.value) = True
            Next colIdx

            If valueMap.count > 1 Then
                For colIdx = 1 To selectedCols.count
                    colName = selectedCols(colIdx)
                    Set cell = tbl.ListColumns(colName).DataBodyRange.Cells(tableRowNum, 1)
                    cell.Interior.color = RGB(255, 230, 180)
                Next colIdx

                firstColVal = tbl.DataBodyRange.Cells(tableRowNum, 2).value
                ReDim mismatchRow(0 To selectedCols.count + 2)
                mismatchRow(0) = rowIdx
                mismatchRow(1) = tbl.DataBodyRange.Cells(tableRowNum, 1).value ' Icon
                mismatchRow(2) = firstColVal

                For colIdx = 1 To selectedCols.count
                    If IsNumeric(values(colIdx)) Then
                        mismatchRow(colIdx + 2) = Round(values(colIdx), 2)
                    Else
                        mismatchRow(colIdx + 2) = Left(CStr(values(colIdx)), 12)
                    End If
                Next colIdx

                mismatchCount = mismatchCount + 1
                ReDim Preserve mismatchList(1 To mismatchCount)
                mismatchList(mismatchCount) = mismatchRow
                
                mismatchKeys.Add tbl.ListColumns(fColIndex).DataBodyRange.Cells(tableRowNum, 1).value

            Else
                For colIdx = 1 To selectedCols.count
                    colName = selectedCols(colIdx)
                    Set cell = tbl.ListColumns(colName).DataBodyRange.Cells(tableRowNum, 1)
                    cell.Interior.ColorIndex = xlColorIndexNone
                Next colIdx
            End If
        End If
SkipRow:
    Next rowIdx
    
' Apply AutoFilter without helper column
    If mismatchKeys.count > 0 Then
        ReDim filterValues(1 To mismatchKeys.count)
        For colIdx = 1 To mismatchKeys.count
            filterValues(colIdx) = mismatchKeys(colIdx)
        Next colIdx
        tbl.Range.AutoFilter Field:=fColIndex, Criteria1:=filterValues, Operator:=xlFilterValues
    End If

    Application.screenUpdating = True

    If mismatchCount > 0 Then
        frmMismatchViewer.LoadMismatchRows mismatchList
        frmMismatchViewer.Show
    Else
        MsgBox "Alle Zeilen stimmen überein.", vbInformation
    End If
    
    Call ResetTableFilters(tbl)
End Sub

Private Function IsInCollection(col As Collection, val As Long) As Boolean
    Dim v
    On Error GoTo NotFound
    For Each v In col
        If v = val Then IsInCollection = True: Exit Function
    Next v
NotFound:
End Function


