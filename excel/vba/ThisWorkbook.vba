
Private Sub Workbook_Calculate()
    MsgBox "Workbook recalculated"
    ' Place your code here
    Call RefreshRibbon
    
End Sub

Private Sub Workbook_SheetCalculate(ByVal Sh As Object)

    'Application.ScreenUpdating = True
'    Application.Calculation = xlCalculationManual
    
    Call RefreshRibbon
End Sub

