

Sub Simulate(Optional full As Boolean)
    Dim appGuard As CAppStateGuard
    Dim logScope As CLogScope

    Set appGuard = b_AppState.BeginFastMode("Simulate")
    Set logScope = Log_Begin("Simulate")

    If IsMissing(full) Then
        'simple
        FullcalcTimer
    ElseIf full Then
        DoubleSimulateTimer
    Else
        FullcalcTimer
    End If
    
    Call RefreshRibbon
    
    'ThisWorkbook.RefreshAll 'to update pivot chart in dashboard
    'AktualisierePivotTablesUndDiagramme
    
End Sub


Sub AktualisierePivotTablesUndDiagramme()

    Dim pt As PivotTable
    Dim ch As ChartObject
    Dim refreshed As Object

    Set refreshed = CreateObject("Scripting.Dictionary")

    ' Jeden PivotCache des Dashboards einmal aktualisieren
    For Each pt In o_Dashboard.PivotTables
        If Not refreshed.Exists(pt.CacheIndex) Then
            pt.PivotCache.Refresh
            refreshed.Add pt.CacheIndex, True
        End If
    Next pt

    ' Alle Diagramme des Dashboards aktualisieren
    For Each ch In o_Dashboard.ChartObjects
        ch.Chart.Refresh
    Next ch

End Sub
