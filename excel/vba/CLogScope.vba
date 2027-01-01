Option Explicit

Private mActive As Boolean
Private mContext As String
Private mAutofit As Boolean
Private mShowIfEntries As Boolean
Private mPopupMode As LogPopupMode


Friend Sub Initialize( _
    ByVal context As String, _
    ByVal autofit As Boolean, _
    ByVal showIfEntries As Boolean, _
    ByVal popupMode As LogPopupMode _
)
    If mActive Then
        Err.Raise _
            Number:=vbObjectError + 1100, _
            Source:="CLogScope.Initialize", _
            Description:="This logging scope is already active."
    End If

    Log_ScopeEnter _
        context:=context, _
        popupMode:=popupMode

    mContext = context
    mAutofit = autofit
    mShowIfEntries = showIfEntries
    mPopupMode = popupMode
    mActive = True
End Sub


Public Sub Finish()
    If Not mActive Then Exit Sub

    ' Mark inactive first to prevent a duplicate close.
    mActive = False

    Log_ScopeExit _
        expectedContext:=mContext, _
        autofit:=mAutofit, _
        showIfEntries:=mShowIfEntries, _
        popupMode:=mPopupMode
End Sub


Private Sub Class_Terminate()
    On Error Resume Next
    Finish
    On Error GoTo 0
End Sub
