Option Explicit

Private mResult As LogPopupResult


Public Function ShowPopup( _
    ByVal level As String, _
    ByVal scope As String, _
    ByVal itemName As String, _
    ByVal message As String _
) As LogPopupResult

    mResult = LogPopupOK

    If Len(scope) > 0 Then
        Me.caption = scope
    Else
        Me.caption = "Meldung"
    End If

    If Len(itemName) > 0 Then
        lblMessage.caption = _
            itemName & vbCrLf & vbCrLf & message
    Else
        lblMessage.caption = message
    End If

    Select Case UCase$(level)
        Case "INFO"
            cmdDisable.caption = "Hinweis-Popups deaktivieren"
            Me.caption = "Information – " & scope

        Case "WARN", "WARNING"
            cmdDisable.caption = "Warnung-Popups deaktivieren"
            Me.caption = "Warnung – " & scope

        Case "ERROR", "ERR"
            cmdDisable.caption = "Fehler-Popups deaktivieren"
            Me.caption = "Fehler – " & scope
            
        Case Else
            cmdDisable.caption = "Popups deaktivieren"
    End Select

    Me.Show vbModal

    ShowPopup = mResult
    Unload Me
End Function


Private Sub cmdOK_Click()
    mResult = LogPopupOK
    Me.Hide
End Sub


Private Sub cmdMute_Click()
    mResult = LogPopupMuteForSession
    Me.Hide
End Sub


Private Sub cmdDisable_Click()
    mResult = LogPopupDisableLevel
    Me.Hide
End Sub


Private Sub UserForm_QueryClose( _
    Cancel As Integer, _
    CloseMode As Integer _
)
    If CloseMode = vbFormControlMenu Then
        Cancel = True
        mResult = LogPopupOK
        Me.Hide
    End If
End Sub

