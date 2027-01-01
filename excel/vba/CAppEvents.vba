Option Explicit

Public WithEvents App As Application
Private isInvalidating As Boolean

' Fires after any calc (manual, automatic, CalculateFull, etc.)
Private Sub App_AfterCalculate()
    On Error Resume Next
    If isInvalidating Then Exit Sub
    isInvalidating = True

    If Not myRibbon Is Nothing Then
        myRibbon.Invalidate               ' or InvalidateControl "yourControlId"
    End If

    isInvalidating = False
End Sub

