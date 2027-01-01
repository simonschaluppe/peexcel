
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


Private Sub Workbook_BeforeClose(Cancel As Boolean)
    ' #419: Nur bei bereits gesicherter Mappe die Berechnung zum Schliessen umstellen.
    ' Bei offenen Aenderungen bleibt die Speicherabfrage vollstaendig bei Excel.
    On Error GoTo LeaveUnchanged
    If Cancel Then Exit Sub
    If Not Me.Saved Then Exit Sub
    If Me.ForceFullCalculation Then Exit Sub

    Me.ForceFullCalculation = True
    ' Nur die Markierung durch den Schalter zuruecknehmen. Kein erneutes Speichern.
    Me.Saved = True
LeaveUnchanged:
End Sub
