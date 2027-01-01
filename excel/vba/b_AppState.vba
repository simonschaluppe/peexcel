Option Explicit


Public Function BeginFastMode( _
    Optional ByVal context As String = vbNullString _
) As CAppStateGuard

    Dim guard As CAppStateGuard

    Set guard = New CAppStateGuard

    guard.Initialize _
        context:=context, _
        screenUpdating:=False, _
        calculation:=xlCalculationManual, _
        displayAlerts:=False, _
        enableEvents:=False

    Set BeginFastMode = guard
End Function


Public Function BeginEventsOff( _
    Optional ByVal context As String = vbNullString _
) As CAppStateGuard

    Dim guard As CAppStateGuard

    Set guard = New CAppStateGuard

    guard.Initialize _
        context:=context, _
        enableEvents:=False

    Set BeginEventsOff = guard
End Function


Public Function BeginSilentMode( _
    Optional ByVal context As String = vbNullString _
) As CAppStateGuard

    Dim guard As CAppStateGuard

    Set guard = New CAppStateGuard

    guard.Initialize _
        context:=context, _
        screenUpdating:=False, _
        displayAlerts:=False, _
        enableEvents:=False

    Set BeginSilentMode = guard
End Function


Public Function BeginStatusScope( _
    Optional ByVal context As String = vbNullString _
) As CAppStateGuard

    Dim guard As CAppStateGuard

    Set guard = New CAppStateGuard

    ' No application setting is changed here.
    ' The current state, including StatusBar, is still captured.
    guard.Initialize context:=context

    Set BeginStatusScope = guard
End Function

