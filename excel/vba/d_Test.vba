'=========================================================
' Deployment test: all names starting with "test_"
' must resolve to a single cell and evaluate true-ish.
'=========================================================
Public Function Deploy_TestNamedRanges() As Boolean
    Dim nm As name
    Dim rng As Range
    Dim shortName As String
    Dim v As Variant

    Dim testCount As Long
    Dim passCount As Long
    Dim failCount As Long

    Deploy_TestNamedRanges = True

    Log_Info "Deploy test", "Checking test_ named ranges"

    For Each nm In ThisWorkbook.names
        shortName = ShortNameFromFullName(nm.name)

        If Left$(shortName, 5) = "test_" Then
            testCount = testCount + 1
            Set rng = Nothing

            On Error Resume Next
            Set rng = nm.RefersToRange
            On Error GoTo 0

            If rng Is Nothing Then
                failCount = failCount + 1
                Deploy_TestNamedRanges = False
                Log_Warn shortName, "FAILED - test range cannot be resolved."

            ElseIf rng.Cells.CountLarge <> 1 Then
                failCount = failCount + 1
                Deploy_TestNamedRanges = False
                Log_Warn shortName, "FAILED - test range is not a single cell: " & rng.Address(External:=True)

            Else
                v = rng.Value2

                If IsError(v) Then
                    failCount = failCount + 1
                    Deploy_TestNamedRanges = False
                    Log_Warn shortName, "FAILED - test cell contains an error."

                ElseIf IsTrueish(v) Then
                    passCount = passCount + 1
                    Log_Info shortName, "PASSED"

                Else
                    failCount = failCount + 1
                    Deploy_TestNamedRanges = False
                    Log_Warn shortName, "FAILED - value is '" & CStr(v) & "'"
                End If
            End If
        End If
    Next nm

    If testCount = 0 Then
        Log_Warn "Deploy test", "No test_ named ranges found."
    End If

    Log_Info "Deploy test summary", _
        "test_ named ranges: " & testCount & _
        ", passed: " & passCount & _
        ", failed: " & failCount
End Function

