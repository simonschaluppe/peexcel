Private Sub CommandButton2_Click()
    Call ShowColumnSelectionDialog
    Unload Me
End Sub

Private Sub CommandButton3_Click()
    Call load_IN_Column("Default", save_output:=False, overwriteMode:="yes_all")
    Range("ka_projektname").value = "Neues Projekt"
    Range("ka_projektname").Parent.Activate
    Unload Me
End Sub

Private Sub CommandButton4_Click()
    ThisWorkbook.FollowHyperlink ("https://github.com/simonschaluppe/peexcel/blob/060be33ec0c7e0f9c96fb344fe27d4b4105f6138/docs/Handbuch%20zur%20Nachweisf%C3%BChrung.pdf")
End Sub

Private Sub Image1_BeforeDragOver(ByVal Cancel As MSForms.ReturnBoolean, ByVal Data As MSForms.DataObject, ByVal x As Single, ByVal Y As Single, ByVal DragState As MSForms.fmDragState, ByVal Effect As MSForms.ReturnEffect, ByVal Shift As Integer)

End Sub

Private Sub Label1_Click()

End Sub

Private Sub Label3_Click()

End Sub

Private Sub UserForm_Click()

End Sub
