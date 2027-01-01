Public Sub LoadMismatchRows(ByRef mismatches() As Variant)
    Dim i As Long, j As Long
    Dim colCount As Long

    If UBound(mismatches) = 0 Then Exit Sub

    colCount = UBound(mismatches(1)) + 1 ' Anzahl der Spalten
    LstMismatchRows.Clear
    LstMismatchRows.ColumnCount = colCount
    For i = LBound(mismatches) To UBound(mismatches)
        LstMismatchRows.AddItem mismatches(i)(0)
        For j = 1 To colCount - 1
            LstMismatchRows.List(LstMismatchRows.ListCount - 1, j) = mismatches(i)(j)
        Next j
        
    Next i
    
    
    LstMismatchRows.ColumnWidths = GenerateColumnWidths(colCount)

End Sub

Private Function GenerateColumnWidths(count As Long) As String
    Dim widths As String
    Dim i As Long
    widths = "30 Pt;30 Pt; 200 Pt;"
    For i = 4 To count
        widths = widths & "100pt;"
    Next i
    GenerateColumnWidths = Left(widths, Len(widths) - 1)
End Function

