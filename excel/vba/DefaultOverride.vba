Public UserDecision As String

Public Sub SetupPrompt(rowName As String, projVal As Variant, defaultVal As Variant, colName As String)
    Me.Label1.caption = "Projekt-Variante: '" & colName & "'" & vbCrLf & _
                        "Variable: '" & rowName & "'" & vbCrLf & _
                            "Projekt-Wert: " & projVal & vbCrLf & _
                            "Default Wert: " & defaultVal & vbCrLf & vbCrLf & _
                            "Möchten Sie den Projekt-Wert übernehmen oder den aktuellen Default-Wert belassen?"
    Me.cmdYes.caption = "Projektwert (" & projVal & ")"
    Me.cmdNo.caption = "Default-Wert (" & defaultVal & ")"
    Me.cmdYesToAll.caption = "Projektwert für alle"
    Me.cmdNoToAll.caption = "Default-Wert für alle"
End Sub

Private Sub cmdYes_Click()
    UserDecision = "yes"
    Me.Hide
End Sub

Private Sub cmdNo_Click()
    UserDecision = "no"
    Me.Hide
End Sub

Private Sub cmdYesToAll_Click()
    UserDecision = "yes_all"
    Me.Hide
End Sub

Private Sub cmdNoToAll_Click()
    UserDecision = "no_all"
    Me.Hide
End Sub

