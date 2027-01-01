Option Explicit

Private Const LOG_SHEET_NAME As String = "LOG"


' =========================================================
' Public types
' =========================================================

Public Enum LogPopupMode
    LogPopupUseSettings = 0
    LogPopupSuppressAll = 1
End Enum


Public Enum LogPopupResult
    LogPopupOK = 0
    LogPopupMuteForSession = 1
    LogPopupDisableLevel = 2
End Enum


' =========================================================
' Logging session state
' =========================================================

Private mLogContext As String
Private mLogHasEntries As Boolean
Private mLogBuffer As Collection
Private mLogNextRow As Long
Private mLogContextStack As Collection
Private mLogDepth As Long

Private mPopupInfos As Boolean
Private mPopupWarnings As Boolean
Private mPopupErrors As Boolean

Private mPopupSuppressDepth As Long
Private mMutedPopupKeys As Object


' =========================================================
' Public scope factory
' =========================================================

Public Function Log_Begin( _
    Optional ByVal context As String = "", _
    Optional ByVal autofit As Boolean = True, _
    Optional ByVal showIfEntries As Boolean = False, _
    Optional ByVal popupMode As LogPopupMode = LogPopupUseSettings _
) As CLogScope

    Dim logScope As CLogScope

    Set logScope = New CLogScope

    logScope.Initialize _
        context:=context, _
        autofit:=autofit, _
        showIfEntries:=showIfEntries, _
        popupMode:=popupMode

    Set Log_Begin = logScope
End Function


' =========================================================
' Internal scope management
' Called by CLogScope
' =========================================================

Public Sub Log_ScopeEnter( _
    ByVal context As String, _
    Optional ByVal popupMode As LogPopupMode = LogPopupUseSettings _
)
    If mLogDepth = 0 Then
        Log_ResetSession
    End If

    If popupMode = LogPopupSuppressAll Then
        mPopupSuppressDepth = mPopupSuppressDepth + 1
    End If

    mLogDepth = mLogDepth + 1
    mLogContextStack.Add context
    mLogContext = context
End Sub


Public Sub Log_ScopeExit( _
    ByVal expectedContext As String, _
    Optional ByVal autofit As Boolean = True, _
    Optional ByVal showIfEntries As Boolean = False, _
    Optional ByVal popupMode As LogPopupMode = LogPopupUseSettings _
)
    Dim ws As Worksheet
    Dim activeContext As String

    If mLogDepth <= 0 Then
        Err.Raise _
            Number:=vbObjectError + 1101, _
            Source:="Log_ScopeExit", _
            Description:="No active logging scope exists."
    End If

    If mLogContextStack Is Nothing Then
        Err.Raise _
            Number:=vbObjectError + 1102, _
            Source:="Log_ScopeExit", _
            Description:="The logging context stack is not initialized."
    End If

    If mLogContextStack.count = 0 Then
        Err.Raise _
            Number:=vbObjectError + 1103, _
            Source:="Log_ScopeExit", _
            Description:="The logging context stack is empty."
    End If

    activeContext = CStr( _
        mLogContextStack(mLogContextStack.count) _
    )

    If StrComp( _
        activeContext, _
        expectedContext, _
        vbBinaryCompare _
    ) <> 0 Then

        Err.Raise _
            Number:=vbObjectError + 1104, _
            Source:="Log_ScopeExit", _
            Description:= _
                "Logging scope mismatch. Active scope: '" & _
                activeContext & "', closing scope: '" & _
                expectedContext & "'."
    End If

    mLogContextStack.Remove mLogContextStack.count
    mLogDepth = mLogDepth - 1

    If popupMode = LogPopupSuppressAll Then
        If mPopupSuppressDepth > 0 Then
            mPopupSuppressDepth = mPopupSuppressDepth - 1
        End If
    End If

    ' Parent scope is still active.
    If mLogDepth > 0 Then
        mLogContext = CStr( _
            mLogContextStack(mLogContextStack.count) _
        )
        Exit Sub
    End If

    ' Outermost scope has finished.
    mLogContext = vbNullString

    Log_Flush

    Set ws = EnsureLogSheet()

    If autofit Then
        ws.Columns("A:E").autofit
    End If

    If showIfEntries And mLogHasEntries Then
        
        ' Log-Blatt gegebenenfalls einblenden
        If ws.Visible <> xlSheetVisible Then
            ws.Visible = xlSheetVisible
        End If
        ws.Activate
        Application.GoTo ws.Range("A2"), True
    End If

    mPopupSuppressDepth = 0
    Set mMutedPopupKeys = Nothing
End Sub


Private Sub Log_ResetSession()
    Dim ws As Worksheet

    Set mLogBuffer = New Collection
    Set mLogContextStack = New Collection
    Set mMutedPopupKeys = CreateObject("Scripting.Dictionary")

    mLogDepth = 0
    mLogContext = vbNullString
    mLogHasEntries = False
    mLogNextRow = 2
    mPopupSuppressDepth = 0

    mPopupInfos = Log_WorkbookBool("popup_infos", False)
    mPopupWarnings = Log_WorkbookBool("popup_warnings", False)
    mPopupErrors = Log_WorkbookBool("popup_errors", False)

    Set ws = EnsureLogSheet()
    ws.Cells.Clear

    ws.Cells(1, 1).value = "Level"
    ws.Cells(1, 2).value = "Timestamp"
    ws.Cells(1, 3).value = "Context"
    ws.Cells(1, 4).value = "Item"
    ws.Cells(1, 5).value = "Result / Message"
End Sub


' =========================================================
' Public logging procedures
'
' Preferred:
'   Log_Info itemName, message
'
' Legacy:
'   Log_Info scope, itemName, message
' =========================================================

Public Sub Log_Info( _
    ByVal itemName As String, _
    ByVal message As String, _
    Optional ByVal additionalMessage As Variant _
)
    Log_Add _
        level:="INFO", _
        itemName:=itemName, _
        message:=Log_CombineMessages(message, additionalMessage)
End Sub


Public Sub Log_Warn( _
    ByVal itemName As String, _
    ByVal message As String, _
    Optional ByVal additionalMessage As Variant _
)
    Log_Add _
        level:="WARN", _
        itemName:=itemName, _
        message:=Log_CombineMessages(message, additionalMessage)
End Sub


Public Sub Log_Error( _
    ByVal itemName As String, _
    ByVal message As String, _
    Optional ByVal additionalMessage As Variant _
)
    Log_Add _
        level:="ERROR", _
        itemName:=itemName, _
        message:=Log_CombineMessages(message, additionalMessage)
End Sub

Private Function Log_CombineMessages( _
    ByVal message As String, _
    Optional ByVal additionalMessage As Variant _
) As String

    If IsMissing(additionalMessage) Then
        Log_CombineMessages = message
    Else
        Log_CombineMessages = _
            message & " | " & CStr(additionalMessage)
    End If
End Function

Private Sub Log_Add( _
    ByVal level As String, _
    ByVal itemName As String, _
    ByVal message As String _
)
    Dim entry(1 To 5) As Variant
    Dim lvl As String

    If mLogDepth <= 0 Or mLogBuffer Is Nothing Then
        Err.Raise _
            Number:=vbObjectError + 1000, _
            Source:="Log_Add", _
            Description:= _
                "Logging was called without an active Log_Begin scope."
    End If

    lvl = UCase$(Trim$(level))

    entry(1) = lvl
    entry(2) = Now
    entry(3) = mLogContext
    entry(4) = itemName
    entry(5) = message

    mLogBuffer.Add entry
    mLogHasEntries = True

    Application.StatusBar = _
        Log_StatusText( _
            level:=lvl, _
            scope:=mLogContext, _
            itemName:=itemName, _
            message:=message _
        )

    Log_MaybeShowPopup _
        level:=lvl, _
        scope:=mLogContext, _
        itemName:=itemName, _
        message:=message
End Sub


' =========================================================
' Popup handling
' =========================================================

Private Sub Log_MaybeShowPopup( _
    ByVal level As String, _
    ByVal scope As String, _
    ByVal itemName As String, _
    ByVal message As String _
)
    Dim popupKey As String
    Dim shouldShow As Boolean
    Dim result As LogPopupResult
    Dim lvl As String

    If mPopupSuppressDepth > 0 Then Exit Sub

    lvl = UCase$(Trim$(level))

    Select Case lvl
        Case "INFO"
            shouldShow = mPopupInfos

        Case "WARN", "WARNING"
            shouldShow = mPopupWarnings

        Case "ERROR", "ERR"
            shouldShow = mPopupErrors

        Case Else
            shouldShow = False
    End Select

    If Not shouldShow Then Exit Sub

    popupKey = _
        lvl & "|" & _
        scope & "|" & _
        itemName & "|" & _
        message

    If Not mMutedPopupKeys Is Nothing Then
        If mMutedPopupKeys.Exists(popupKey) Then Exit Sub
    End If

    result = frmLogPopup.ShowPopup( _
        level:=lvl, _
        scope:=scope, _
        itemName:=itemName, _
        message:=message _
    )

    Select Case result
        Case LogPopupMuteForSession
            If mMutedPopupKeys Is Nothing Then
                Set mMutedPopupKeys = _
                    CreateObject("Scripting.Dictionary")
            End If

            mMutedPopupKeys(popupKey) = True

        Case LogPopupDisableLevel
            Log_DisablePopupLevel lvl
    End Select
End Sub


Private Sub Log_DisablePopupLevel(ByVal level As String)
    Select Case UCase$(Trim$(level))
        Case "INFO"
            mPopupInfos = False
            Log_SetWorkbookBool "popup_infos", False

        Case "WARN", "WARNING"
            mPopupWarnings = False
            Log_SetWorkbookBool "popup_warnings", False

        Case "ERROR", "ERR"
            mPopupErrors = False
            Log_SetWorkbookBool "popup_errors", False
    End Select
End Sub


Private Sub Log_SetWorkbookBool( _
    ByVal nameName As String, _
    ByVal newValue As Boolean _
)
    Dim nm As name

    On Error Resume Next
    Set nm = ThisWorkbook.names(nameName)
    On Error GoTo 0

    If nm Is Nothing Then Exit Sub

    On Error Resume Next

    Err.Clear
    nm.RefersToRange.Value2 = newValue

    If Err.Number <> 0 Then
        Err.Clear

        If newValue Then
            nm.RefersTo = "=TRUE"
        Else
            nm.RefersTo = "=FALSE"
        End If
    End If

    On Error GoTo 0
End Sub


' =========================================================
' Status bar
' =========================================================

Private Function Log_StatusText( _
    ByVal level As String, _
    ByVal scope As String, _
    ByVal itemName As String, _
    ByVal message As String _
) As String

    Dim text As String

    Select Case UCase$(level)
        Case "WARN", "WARNING"
            text = "Warnung: "

        Case "ERROR", "ERR"
            text = "Fehler: "
    End Select

    If Len(scope) > 0 Then
        text = text & scope
    End If

    If Len(itemName) > 0 Then
        If Len(scope) > 0 Then
            text = text & " | "
        End If

        text = text & itemName
    End If

    If Len(text) > 0 Then
        text = text & ": "
    End If

    text = text & message

    text = Replace(text, vbCrLf, " | ")
    text = Replace(text, vbCr, " | ")
    text = Replace(text, vbLf, " | ")

    Log_StatusText = text
End Function


' =========================================================
' Buffer and output
' =========================================================

Public Sub Log_Flush()
    Dim ws As Worksheet
    Dim n As Long
    Dim arr() As Variant
    Dim entry As Variant
    Dim i As Long
    Dim j As Long

    If mLogBuffer Is Nothing Then Exit Sub
    If mLogBuffer.count = 0 Then Exit Sub

    Set ws = EnsureLogSheet()
    n = mLogBuffer.count

    ReDim arr(1 To n, 1 To 5)

    For i = 1 To n
        entry = mLogBuffer(i)

        For j = 1 To 5
            arr(i, j) = entry(j)
        Next j
    Next i

    ws.Cells(mLogNextRow, 1).Resize(n, 5).value = arr
    Debug.Print entry(1), entry(2), entry(3), entry(4), entry(5)
    mLogNextRow = mLogNextRow + n

    Set mLogBuffer = New Collection
End Sub


Public Function Log_HasEntries() As Boolean
    Log_HasEntries = mLogHasEntries
End Function


Public Sub Log_ShowIfEntries()
    If Not mLogHasEntries Then Exit Sub
    EnsureLogSheet.Activate
End Sub


' =========================================================
' Sheet and setting helpers
' =========================================================

Private Function EnsureLogSheet() As Worksheet
    On Error Resume Next
    Set EnsureLogSheet = _
        ThisWorkbook.Worksheets(LOG_SHEET_NAME)
    On Error GoTo 0

    If EnsureLogSheet Is Nothing Then
        Set EnsureLogSheet = _
            ThisWorkbook.Worksheets.Add( _
                after:=ThisWorkbook.Worksheets( _
                    ThisWorkbook.Worksheets.count _
                ) _
            )

        EnsureLogSheet.name = LOG_SHEET_NAME
    End If
End Function


Private Function Log_WorkbookBool( _
    ByVal nameName As String, _
    Optional ByVal defaultValue As Boolean = False _
) As Boolean

    Dim nm As name
    Dim v As Variant

    On Error Resume Next
    Set nm = ThisWorkbook.names(nameName)
    On Error GoTo 0

    If nm Is Nothing Then
        Log_WorkbookBool = defaultValue
        Exit Function
    End If

    On Error Resume Next
    v = nm.RefersToRange.Value2

    If Err.Number <> 0 Then
        Err.Clear
        v = Application.Evaluate(nm.RefersTo)
    End If

    On Error GoTo 0

    If IsError(v) Or Len(Trim$(CStr(v))) = 0 Then
        Log_WorkbookBool = defaultValue
    Else
        Log_WorkbookBool = CBool(v)
    End If
End Function
