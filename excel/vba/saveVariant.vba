Private Sub CommandButton1_Click()
    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope

    Set appGuard = b_AppState.BeginStatusScope("Speicher-Dialog")
    Set logScope = Log_Begin("Speicher-Dialog")

    Dim columnName As String
    Dim OriginalName As String
    Dim Confirmed As Boolean
    Dim wsIN As Worksheet
    Dim tableIN As ListObject
    Dim existingCol As ListColumn
    Dim userChoice As VbMsgBoxResult
    Dim prompt As String

    Confirmed = False
    Set wsIN = ThisWorkbook.Sheets("IN")
    Set tableIN = wsIN.ListObjects("IN")
    
    ' User Input empty?
    If ProjectName.value <> "" And VariantName.value <> "" Then
        columnName = ProjectName.value & " | " & VariantName.value
    ElseIf ProjectName.value <> "" Then
        columnName = ProjectName.value
    ElseIf VariantName.value <> "" Then
        columnName = VariantName.value
    Else
        MsgBox "Variantenname wurde nicht angegeben. Speichervorgang wurde abgebrochen.", vbExclamation
            Exit Sub
    End If
            
    Do While Not Confirmed

        On Error Resume Next
        Set existingCol = Nothing
        Set existingCol = tableIN.ListColumns(columnName)
        On Error GoTo 0
        
        ' Check if variant name is already present
        If Not existingCol Is Nothing Then
            userChoice = MsgBox("Spalte '" & columnName & "' existiert bereits in der IN-Tabelle." & vbCrLf & _
                                "Möchten Sie sie überschreiben?", _
                                vbYesNoCancel + vbQuestion, "Überschreiben bestätigen")

            Select Case userChoice
                Case vbYes
                    Confirmed = True ' Proceed with original name
                Case vbNo
                    Confirmed = False
                    prompt = "Geben Sie ein anderes Kürzel an:"
                    columnName = columnName & "_2"
                    
                Case vbCancel
                    Exit Sub
            End Select
        Else
            Confirmed = True ' Name is available
        End If
    Loop

    ' Call the save function with confirmed column name
    Log_Info columnName, "speichere Variante..."

    
    Range("ka_projektname") = ProjectName.value
    Range("ka_variantenname") = VariantName.value
    
    Call save(columnName)
    
    'Close User Form
    Unload Me
    
End Sub

Private Sub CancelBtn_Click()
 Unload Me

End Sub

Private Sub Label1_Click()

End Sub

Private Sub ProjectName_Change()

End Sub

Private Sub UserForm_Click()

End Sub

Private Sub VariantName_Change()

End Sub
