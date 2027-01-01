' Cached STAGE destinations, keyed by var_name.
'
' Item = Range : Write to referenced input cell.
' Item = False : Write directly to STAGE.
'
' Cache is valid only while the IN structure is unchanged.
Private mStageTargetCache As Object

Private Const TRACE_STAGE_TARGET_DETAILS As Boolean = False

Private mResolveCalls As Long
Private mCacheHits As Long
Private mCacheMisses As Long
Private mEvaluations As Long
Private mReferenceWrites As Long
Private mDirectWrites As Long

' ============================================================
' STAGE TARGET CACHE
'
' The cache maps var_name to a resolved write destination.
'
'   Range -> referenced worksheet cell
'   False -> direct STAGE write
'
' Cached destinations are reused only within a batch whose
' IN structure remains unchanged.
'
' Standalone scenario loads clear the cache automatically.
' Batch callers must clear it once before their loop.
' ============================================================

Private Sub EnsureStageTargetCache()

    If mStageTargetCache Is Nothing Then
        Set mStageTargetCache = CreateObject("Scripting.Dictionary")
        mStageTargetCache.CompareMode = vbTextCompare
    End If

End Sub


' Explicitly invalidate all cached destinations.
' Does not change worksheet values or formulas.
Public Sub ClearStageTargetCache()

    Set mStageTargetCache = Nothing

End Sub

' ============================================================
' ResolveStageTargetCell
'
' Resolves the destination for a scenario input.
'
' Cache:
'   Key   = var_name
'   Value = Range (reference write) or False (direct write)
'
' On cache miss:
'   - Evaluate the STAGE cell formula as before.
'   - If a Range is returned, cache that Range.
'   - Otherwise cache the direct-write decision.
'
' On cache hit:
'   - Return the cached Range, or Nothing for direct writes.
'   - No Evaluate call is necessary.
'
' An empty var_name disables caching for that call.
'
' Important:
'   Cache entries are NOT validated against current formulas.
'   The caller must guarantee that the IN structure remains
'   unchanged while the cache is reused.
'
' Returns:
'   Range   -> Write to referenced cell
'   Nothing -> Write directly into STAGE
'
' Does not inspect ka. The caller selects applicable rows.
' ============================================================
Private Function ResolveStageTargetCell( _
    ByVal stageCell As Range, _
    Optional ByVal varName As String = "") As Range

    Dim cacheKey As String
    Dim f As String
    Dim cellRef As Range

    mResolveCalls = mResolveCalls + 1

    cacheKey = Trim$(varName)

    ' --------------------------------------------------------
    ' 1. Cache lookup
    ' --------------------------------------------------------
    If Len(cacheKey) > 0 Then

        EnsureStageTargetCache

        If mStageTargetCache.Exists(cacheKey) Then

            mCacheHits = mCacheHits + 1

            ' Range entries represent reference-based writes.
            ' False entries represent direct STAGE writes.
            If IsObject(mStageTargetCache.item(cacheKey)) Then

                Set ResolveStageTargetCell = _
                    mStageTargetCache.item(cacheKey)

            End If

            If TRACE_STAGE_TARGET_DETAILS Then
                TraceStageTarget "CACHE HIT", stageCell, cacheKey
            End If

            Exit Function
        End If
    End If

    mCacheMisses = mCacheMisses + 1

    ' --------------------------------------------------------
    ' 2. Resolve destination using existing Evaluate logic
    ' --------------------------------------------------------
    f = CStr(stageCell.Formula)

    If Len(f) > 0 Then

        mEvaluations = mEvaluations + 1

        On Error Resume Next
        Set cellRef = ThisWorkbook.Worksheets("IN").Evaluate(f)
        On Error GoTo 0

    End If

    ' --------------------------------------------------------
    ' 3. Cache destination
    ' --------------------------------------------------------
    If Len(cacheKey) > 0 Then

        If cellRef Is Nothing Then

            ' Direct STAGE write.
            mStageTargetCache.Add cacheKey, False

        Else

            ' Store the actual Range object.
            Set mStageTargetCache(cacheKey) = cellRef

        End If

    End If

    Set ResolveStageTargetCell = cellRef

    If TRACE_STAGE_TARGET_DETAILS Then

        If cellRef Is Nothing Then
            TraceStageTarget "DIRECT RESOLVED", _
                stageCell, cacheKey
        Else
            TraceStageTarget "REFERENCE RESOLVED", _
                stageCell, _
                cacheKey & " -> " & _
                cellRef.Address(External:=True)
        End If

    End If

End Function
' ============================================================
' WriteValToStageCellReference
'
' Applies a value to its scenario input destination.
'
' If STAGE resolves to a Range:
'   Write to the referenced cell, preserving STAGE formula.
'
' Otherwise:
'   Write directly into STAGE.
'
' varName enables destination caching.
' Existing callers without varName remain supported but
' perform a fresh resolution each time.
'
' The function returns True after a successful write.
' Write errors propagate to the calling procedure.
' ============================================================
Public Function WriteValToStageCellReference( _
    ByVal stageCell As Range, _
    ByVal val As Variant, _
    Optional ByVal varName As String = "") As Boolean

    Dim cellRef As Range

    Set cellRef = ResolveStageTargetCell(stageCell, varName)

    If Not cellRef Is Nothing Then

        cellRef.Value2 = val
        mReferenceWrites = mReferenceWrites + 1

        If TRACE_STAGE_TARGET_DETAILS Then
            TraceStageTarget "REFERENCE WRITE", stageCell, _
                varName & " -> " & _
                cellRef.Address(External:=True)
        End If

    Else

        stageCell.Value2 = val
        mDirectWrites = mDirectWrites + 1

        If TRACE_STAGE_TARGET_DETAILS Then
            TraceStageTarget "DIRECT WRITE", _
                stageCell, varName
        End If

    End If

    WriteValToStageCellReference = True

End Function

' ============================================
' Scenario loading
' ============================================
Public Sub load_IN_Column( _
    colName As String, _
    Optional save_output As Boolean = True, _
    Optional overwriteMode As String = "", _
    Optional reuseCache As Boolean = False _
)
    Dim logScope As CLogScope
    Dim appGuard As CAppStateGuard
    
    Set logScope = Log_Begin("load_IN_Column", showIfEntries:=True)
    Set appGuard = b_AppState.BeginFastMode("load_IN_Column: " & colName)
    
    Dim tableIN As ListObject
    Dim loadCol As ListColumn
    Dim stageCol As ListColumn
    Dim kaCol As ListColumn
    Dim defaultCol As ListColumn
    Dim varNameCol As ListColumn
    Dim defaultCount As Long
    Dim cacheSizeBefore As Long
    
    Dim arrLoad As Variant
    Dim arrKA As Variant
    Dim arrDefault As Variant
    Dim arrVarName As Variant
    
    Dim lastRowIndex As Long
    Dim i As Long
    
    Dim loadVal As Variant
    Dim defaultVal As Variant
    Dim kaVal As Variant
    Dim rowName As String
    
    On Error GoTo LoadError

    Set tableIN = getTable("IN")
    ResetTableFilters tableIN
    
    Dim oldActiveSheet As Worksheet
    Dim switchedAwayFromIN As Boolean
    
    Set oldActiveSheet = ActiveSheet
    switchedAwayFromIN = False
    
    If ActiveSheet.name = "IN" Then
        i01_District.Activate   ' switch to District, because being on IN while loading is slow
        switchedAwayFromIN = True
    End If
    
    Set loadCol = tableIN.ListColumns(colName)
    Set stageCol = tableIN.ListColumns("STAGE")
    Set kaCol = tableIN.ListColumns("KA")
    Set defaultCol = tableIN.ListColumns("Default")
    Set varNameCol = tableIN.ListColumns("var_name")
    
    lastRowIndex = tableIN.ListRows.count
    
    arrLoad = loadCol.DataBodyRange.Value2
    arrKA = kaCol.DataBodyRange.Value2
    arrDefault = defaultCol.DataBodyRange.Value2
    arrVarName = varNameCol.DataBodyRange.Value2
    
' Standalone calls rebuild the mapping.
' Batch calls reuse the mapping prepared by their caller.
    If Not reuseCache Then
        ClearStageTargetCache
    End If
    
    EnsureStageTargetCache
    ResetStageTargetDiagnostics
    
    cacheSizeBefore = mStageTargetCache.count
     
    For i = 1 To lastRowIndex
        kaVal = arrKA(i, 1)
        If kaVal <> 1 And kaVal <> 2 Then GoTo NextIteration
        
        If (i Mod 25) = 0 Then
            Application.StatusBar = "Variante '" & colName & "': Lade Parameter ... (" & i & "/" & lastRowIndex & ") ..."
        End If
        
        rowName = CStr(arrVarName(i, 1))
        loadVal = arrLoad(i, 1)
        defaultVal = arrDefault(i, 1)
        
        If IsError(loadVal) Then
            Log_Warn rowName, _
                "Fehlerwert -> Default angenommen: " & CStr(defaultVal)
            loadVal = defaultVal
            defaultCount = defaultCount + 1
        
        ElseIf IsEmpty(loadVal) Then
            Log_Warn rowName, _
                "Fehlender Wert -> Default angenommen: " & CStr(defaultVal)
            loadVal = defaultVal
            defaultCount = defaultCount + 1
        
        ElseIf VarType(loadVal) = vbString Then
            If Trim$(CStr(loadVal)) = "" Then
                Log_Warn rowName, _
                    "Leerer String -> Default angenommen: " & CStr(defaultVal)
                loadVal = defaultVal
                defaultCount = defaultCount + 1
            End If
        End If
        
        Call WriteValToStageCellReference( _
            stageCol.DataBodyRange.Cells(i, 1), _
            loadVal, _
            rowName)
        
NextIteration:
    Next i
    
    LogStageTargetDiagnostics colName
    
    Log_Info "STAGE cache: " & colName, _
        "Entries before=" & cacheSizeBefore & _
        "; Entries after=" & mStageTargetCache.count & _
        "; Net change=" & (mStageTargetCache.count - cacheSizeBefore) & _
        "; Hits=" & mCacheHits & _
        "; Misses=" & mCacheMisses
    
    If defaultCount > 0 Then
        Log_Warn colName, _
            defaultCount & " fehlende oder ungültige Eingabewerte " & _
            "wurden durch aktuelle Defaults ersetzt. " & _
            IIf(save_output, _
                "Die Annahmen werden beim Speichern dauerhaft " & _
                "in die Variante übernommen.", _
                "Die Annahmen wurden nur in STAGE angewendet.")
    Else
        Log_Info colName, _
            "Keine Default-Ergänzungen erforderlich."
    End If

    If save_output Then save colName
    Log_Info colName, "Variante erfolgreich geladen!"

CleanExit:
    Exit Sub

LoadError:
    Log_Error colName, _
        "Fehler beim Laden der Variante: " & _
        "Err " & Err.Number & " - " & Err.Description & _
        " | Zeile: " & Erl
    Resume CleanExit

End Sub

' ============================================================
' ResetStageTargetDiagnostics
'
' Resets diagnostic counters for the next scenario load.
' Does NOT clear or modify mStageTargetCache.
' ============================================================
Private Sub ResetStageTargetDiagnostics()
    mResolveCalls = 0
    mCacheHits = 0
    mCacheMisses = 0
    mEvaluations = 0
    mReferenceWrites = 0
    mDirectWrites = 0
End Sub


' ============================================================
' TraceStageTarget
'
' Optional detailed trace of cache and write operations.
' Uses the existing logging infrastructure.
'
' Disabled by default to avoid excessive LOG entries.
' ============================================================
Private Sub TraceStageTarget( _
    ByVal operation As String, _
    ByVal stageCell As Range, _
    Optional ByVal details As String = "")

    If Not TRACE_STAGE_TARGET_DETAILS Then Exit Sub

    Log_Info "STAGE " & operation, _
        stageCell.Address(External:=True) & _
        IIf(Len(details) > 0, " | " & details, "")
End Sub


' ============================================================
' LogStageTargetDiagnostics
'
' Writes one summary per scenario load.
' Counters reflect operations since the last reset.
' ============================================================
Private Sub LogStageTargetDiagnostics( _
    ByVal scenarioName As String)

    Log_Info "STAGE resolution: " & scenarioName, _
        "Calls=" & mResolveCalls & _
        "; Cache hits=" & mCacheHits & _
        "; Cache misses=" & mCacheMisses & _
        "; Evaluations=" & mEvaluations & _
        "; Reference writes=" & mReferenceWrites & _
        "; Direct writes=" & mDirectWrites

End Sub

