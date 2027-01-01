Option Explicit

Private mActive As Boolean
Private mContext As String

Private mScreenUpdating As Boolean
Private mCalculation As XlCalculation
Private mDisplayAlerts As Boolean
Private mEnableEvents As Boolean
Private mStatusBar As Variant


Friend Sub Initialize( _
    Optional ByVal context As String = vbNullString, _
    Optional ByVal screenUpdating As Variant, _
    Optional ByVal calculation As Variant, _
    Optional ByVal displayAlerts As Variant, _
    Optional ByVal enableEvents As Variant _
)
    Dim errNumber As Long
    Dim errDescription As String

    If mActive Then
        Err.Raise _
            Number:=vbObjectError + 1200, _
            Source:="CAppStateGuard.Initialize", _
            Description:="This application-state guard is already active."
    End If

    mContext = context
    
    Application.StatusBar = ""
    ' Capture the state before changing anything.
    mScreenUpdating = Application.screenUpdating
    mCalculation = Application.calculation
    mDisplayAlerts = Application.displayAlerts
    mEnableEvents = Application.enableEvents
    mStatusBar = Application.StatusBar

    ' From here onward the captured state can be restored safely.
    mActive = True

    On Error GoTo InitializeError

    If Not IsMissing(enableEvents) Then
        Application.enableEvents = CBool(enableEvents)
    End If

    If Not IsMissing(displayAlerts) Then
        Application.displayAlerts = CBool(displayAlerts)
    End If

    If Not IsMissing(calculation) Then
        Application.calculation = CLng(calculation)
    End If

    If Not IsMissing(screenUpdating) Then
        Application.screenUpdating = CBool(screenUpdating)
    End If

    Exit Sub

InitializeError:
    errNumber = Err.Number
    errDescription = Err.Description

    Restore

    Err.Raise _
        Number:=errNumber, _
        Source:="CAppStateGuard.Initialize", _
        Description:=errDescription
End Sub


Public Sub Restore()
    If Not mActive Then Exit Sub

    ' Prevent duplicate restoration through Class_Terminate.
    mActive = False

    On Error Resume Next

    Application.enableEvents = mEnableEvents
    Application.displayAlerts = mDisplayAlerts
    Application.calculation = mCalculation
    Application.screenUpdating = mScreenUpdating
    Application.StatusBar = mStatusBar

    On Error GoTo 0
End Sub


Private Sub Class_Terminate()
    On Error Resume Next
    Restore
    On Error GoTo 0
End Sub

