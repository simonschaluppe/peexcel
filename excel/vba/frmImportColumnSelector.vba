Private Sub btnImportOK_Click()
    Application.StatusBar = "Importing..."
    Me.Hide
End Sub

Public Function GetSelectedImportColumns() As Collection
    Dim i As Long
    Dim selectedCols As New Collection

    With Me.lstImportColumns
        For i = 0 To .ListCount - 1
            If .selected(i) Then selectedCols.Add .List(i)
        Next i
    End With

    Set GetSelectedImportColumns = selectedCols
End Function

Private Sub btnAll_Click()
    Dim i As Long
    With Me.lstImportColumns
        For i = 0 To .ListCount - 1: .selected(i) = True: Next i
    End With
    Me.Hide
End Sub
