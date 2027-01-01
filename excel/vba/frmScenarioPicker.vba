



Option Explicit

Private mConfirmed As Boolean
Private mSelected As Collection
Private mAllowMultiple As Boolean

' Initialisierung durch die zentrale Auswahlfunktion.
Public Sub Configure( _
    ByVal headers As Variant, _
    ByVal preselected As Collection, _
    ByVal allowMultiple As Boolean, _
    ByVal dialogTitle As String)

    Dim i As Long
    Dim v As Variant

    mConfirmed = False
    Set mSelected = Nothing
    mAllowMultiple = allowMultiple

    Me.caption = dialogTitle

    With Me.lstColumns
        .Clear

        If allowMultiple Then
            .MultiSelect = fmMultiSelectMulti
        Else
            .MultiSelect = fmMultiSelectSingle
        End If

        For i = LBound(headers) To UBound(headers)
            .AddItem CStr(headers(i))
        Next i
    End With

    btnAll.Enabled = allowMultiple
    btnInvert.Enabled = allowMultiple

    ' Optionale Vorauswahl anhand exakter Spaltennamen.
    If Not preselected Is Nothing Then
        For i = 0 To lstColumns.ListCount - 1
            For Each v In preselected
                If StrComp( _
                    CStr(lstColumns.List(i)), _
                    CStr(v), _
                    vbBinaryCompare) = 0 Then

                    lstColumns.selected(i) = True
                    Exit For
                End If
            Next v

            If Not allowMultiple Then
                If lstColumns.ListIndex >= 0 Then Exit For
            End If
        Next i
    End If

    UpdateSelectionCount
End Sub

' Ergebniszugriff nach Schließen des Dialogs.
Public Property Get Confirmed() As Boolean
    Confirmed = mConfirmed
End Property

Public Property Get SelectedColumns() As Collection
    Set SelectedColumns = mSelected
End Property

Private Sub btnAll_Click()
    Dim i As Long

    If Not mAllowMultiple Then Exit Sub

    For i = 0 To lstColumns.ListCount - 1
        lstColumns.selected(i) = True
    Next i

    UpdateSelectionCount
End Sub

Private Sub btnNone_Click()
    Dim i As Long

    For i = 0 To lstColumns.ListCount - 1
        lstColumns.selected(i) = False
    Next i

    UpdateSelectionCount
End Sub

Private Sub btnInvert_Click()
    Dim i As Long

    If Not mAllowMultiple Then Exit Sub

    For i = 0 To lstColumns.ListCount - 1
        lstColumns.selected(i) = Not lstColumns.selected(i)
    Next i

    UpdateSelectionCount
End Sub

Private Sub btnOK_Click()
    Dim i As Long
    Dim result As New Collection

    For i = 0 To lstColumns.ListCount - 1
        If lstColumns.selected(i) Then
            result.Add CStr(lstColumns.List(i))
        End If
    Next i

    If result.count = 0 Then
        MsgBox "Bitte mindestens eine Variante auswählen.", _
               vbExclamation
        Exit Sub
    End If

    Set mSelected = result
    mConfirmed = True

    Me.Hide
End Sub

Private Sub btnCancel_Click()
    mConfirmed = False
    Set mSelected = Nothing
    Me.Hide
End Sub



' Schließen über das X entspricht Abbrechen.
Private Sub UserForm_QueryClose( _
    Cancel As Integer, _
    CloseMode As Integer)

    If CloseMode = vbFormControlMenu Then
        Cancel = True
        btnCancel_Click
    End If
End Sub

Private Sub lstColumns_Click()
    UpdateSelectionCount
End Sub

Private Sub lstColumns_Change()
    UpdateSelectionCount
End Sub

Private Sub UpdateSelectionCount()
    Dim i As Long
    Dim n As Long

    For i = 0 To lstColumns.ListCount - 1
        If lstColumns.selected(i) Then n = n + 1
    Next i

    lblSelectionCount.caption = _
        n & " von " & lstColumns.ListCount & _
        " Varianten ausgewählt"
End Sub


