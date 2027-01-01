
Option Explicit

Public selectedCols As Collection

Private Sub UserForm_Initialize()

    With lstSets
        .Clear
        .ColumnCount = 2
        .ColumnWidths = "230 pt;0 pt"
        .MultiSelect = fmMultiSelectMulti
        .ListStyle = fmListStyleOption
    End With

    AddSet "Standardauswahl", "standard"
    AddSet "Wetter und Zeit", "weather"
    AddSet "Wärme, Kühlung, Warmwasser", "thermal"
    AddSet "Strombedarf und Netz", "electricity"
    AddSet "Photovoltaik", "pv"
    AddSet "Speicher und Flexibilität", "flexibility"
    AddSet "Elektromobilität", "mobility"
    AddSet "Alle Zeitreihen", "all"

    lstSets.selected(0) = True

    UpdateCount
End Sub


Private Sub AddSet( _
    ByVal caption As String, _
    ByVal setKey As String)

    Dim i As Long

    lstSets.AddItem caption
    i = lstSets.ListCount - 1
    lstSets.List(i, 1) = setKey
End Sub


Private Function selectedSets() As Collection

    Dim result As New Collection
    Dim i As Long

    For i = 0 To lstSets.ListCount - 1
        If lstSets.selected(i) Then
            result.Add CStr(lstSets.List(i, 1))
        End If
    Next i

    Set selectedSets = result
End Function


Private Sub UpdateCount()

    Dim sets As Collection
    Dim cols As Collection

    Set sets = selectedSets()

    If sets.count = 0 Then
        lblCount.caption = "Keine Auswahl"
        Exit Sub
    End If

    Set cols = ResolveSIMExportSets(sets)

    lblCount.caption = cols.count & _
        " Zeitreihen für den Export ausgewählt"
End Sub


Private Sub lstSets_Change()
    UpdateCount
End Sub

Private Sub cmdStandard_Click()

    Dim i As Long

    For i = 0 To lstSets.ListCount - 1
        lstSets.selected(i) = (i = 0)
    Next i

    UpdateCount
End Sub


Private Sub cmdExport_Click()

    Dim sets As Collection

    Set sets = selectedSets()

    If sets.count = 0 Then
        MsgBox "Bitte mindestens ein Set auswählen.", _
            vbExclamation
        Exit Sub
    End If

    Set selectedCols = ResolveSIMExportSets(sets)

    If selectedCols.count = 0 Then
        MsgBox "Keine Zeitreihen gefunden.", _
            vbExclamation
        Exit Sub
    End If

    Me.Hide
End Sub


Private Sub cmdCancel_Click()
    Set selectedCols = Nothing
    Me.Hide
End Sub


Private Sub UserForm_QueryClose( _
    Cancel As Integer, _
    CloseMode As Integer)

    If CloseMode = vbFormControlMenu Then
        Cancel = True
        cmdCancel_Click
    End If
End Sub


