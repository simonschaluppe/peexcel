Private Sub Worksheet_Change(ByVal target As Range)

    ' Alle relevanten Named Ranges auf diesem Blatt
    Dim namedAreas As Variant
    namedAreas = Array("preset_selection_declaration")

    Dim i As Long
    Dim checkRange As Range

    For i = LBound(namedAreas) To UBound(namedAreas)
        On Error Resume Next
        Set checkRange = Me.Range(namedAreas(i))
        On Error GoTo 0

        If Not checkRange Is Nothing Then
            If Not Intersect(target, checkRange) Is Nothing Then
                If Not IsEmpty(target.value) Then
                    Call LoadPreset(target.value)
                    Exit For
                End If
            End If
        End If
    Next i
End Sub
