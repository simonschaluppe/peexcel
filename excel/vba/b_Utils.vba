

Public Sub SetSheetVisibility( _
    ByVal sheetName As String, _
    ByVal makeVisible As Boolean)

    Dim ws As Worksheet
    Set ws = ThisWorkbook.Worksheets(sheetName)

    If makeVisible Then
        ws.Visible = xlSheetVisible
    Else
        ws.Visible = xlSheetHidden
    End If
End Sub


Function JoinArraysUnique(a As Variant, b As Variant) As Variant
    Dim c As New Collection
    Dim i As Long
    
    On Error Resume Next
    
    For i = LBound(a) To UBound(a)
        c.Add a(i), CStr(a(i))
    Next i
    
    For i = LBound(b) To UBound(b)
        c.Add b(i), CStr(b(i))
    Next i
    
    On Error GoTo 0
    
    JoinArraysUnique = CollectionToArray(c)
End Function
' Helper: interpretiert WAHR/TRUE/JA/1/X (auch echtes Boolean True) als True
Public Function IsTrueish(ByVal v As Variant) As Boolean
    If VarType(v) = vbBoolean Then
        IsTrueish = CBool(v)
        Exit Function
    End If
    Dim s As String
    s = LCase$(Trim$(CStr(v)))
    IsTrueish = (s = "wahr" Or s = "true" Or s = "ja" Or s = "1" Or s = "x")
End Function

Public Function CollectionToArray(col As Collection) As Variant
    Dim arr() As Variant
    Dim i As Long
    ReDim arr(0 To col.count - 1)
    For i = 1 To col.count
        arr(i - 1) = col(i)
    Next i
    CollectionToArray = arr
End Function

Public Function RangeToCollection(ByVal rng As Range) As Collection
    Dim result As New Collection
    Dim cell As Range, value As String
    For Each cell In rng.Cells
        value = Trim$(CStr(cell.Value2))
        If Len(value) > 0 Then result.Add value
    Next cell
    Set RangeToCollection = result
End Function

Public Function ArrayToCollection(arr As Variant) As Collection
    Dim result As New Collection
    For i = LBound(arr) To UBound(arr)
        result.Add arr(i)
    Next i
    Set ArrayToCollection = result
End Function

Public Function SafeNameRange( _
    ByVal nameStr As String, _
    Optional ByVal ws As Worksheet = Nothing _
) As Range

    On Error Resume Next

    ' Standard resolution
    Set SafeNameRange = _
        ThisWorkbook.names(nameStr).RefersToRange

    ' Fallback for structured table references
    If SafeNameRange Is Nothing Then
        If Not ws Is Nothing Then
            Set SafeNameRange = ws.Range(nameStr)
        End If
    End If

    On Error GoTo 0

End Function

Public Function SafeNameValue( _
    ByVal nameStr As String, _
    Optional ByVal fallback As String = "#Name not found: " _
) As String

    Dim rng As Range
    Dim v As Variant

    On Error GoTo FailSafe

    Set rng = SafeNameRange(nameStr)

    If rng Is Nothing Then GoTo FailSafe
    If rng.Cells.CountLarge <> 1 Then GoTo FailSafe

    v = rng.value

    If IsError(v) Then
        SafeNameValue = fallback
    ElseIf IsEmpty(v) Then
        SafeNameValue = ""
    Else
        SafeNameValue = CStr(v)
    End If

    Exit Function

FailSafe:
    SafeNameValue = fallback & nameStr

End Function


Public Function ValuesMatch(ByVal a As Variant, ByVal b As Variant) As Boolean
    If IsNumeric(a) And IsNumeric(b) Then
        ValuesMatch = Abs(CDbl(a) - CDbl(b)) < 0.000000001
    Else
        ValuesMatch = Trim$(CStr(a)) = Trim$(CStr(b))
    End If
End Function

Public Function TryGetINNamedRange(ByVal rangeName As String, ByRef rng As Range) As Boolean
    Set rng = Nothing

    On Error Resume Next
    Set rng = ThisWorkbook.Worksheets("IN").Range(rangeName)
    On Error GoTo 0

    TryGetINNamedRange = Not rng Is Nothing
End Function

Public Function ShortNameFromFullName(ByVal fullName As String) As String
    Dim p As Long

    p = InStrRev(fullName, "!")

    If p > 0 Then
        ShortNameFromFullName = Mid$(fullName, p + 1)
    Else
        ShortNameFromFullName = fullName
    End If

    ShortNameFromFullName = Replace(ShortNameFromFullName, "'", "")
End Function

'=========================================================
' Utility: build lookup once
'
' Returns dictionary:
'   key   = cell.Address(External:=True)
'   value = Name object
'=========================================================

Public Function BuildNamedRangeDictionary(ByVal targetRange As Range) As Object
    Dim dict As Object
    Dim nm As name
    Dim refRng As Range
    Dim key As String

    Set dict = CreateObject("Scripting.Dictionary")
    dict.CompareMode = 1 ' vbTextCompare

    For Each nm In ThisWorkbook.names
        Set refRng = Nothing

        On Error Resume Next
        Set refRng = nm.RefersToRange
        On Error GoTo 0

        If Not refRng Is Nothing Then
            If refRng.Cells.CountLarge = 1 Then
                If refRng.Worksheet.name = targetRange.Worksheet.name Then
                    If Not Intersect(refRng, targetRange) Is Nothing Then
                        key = refRng.Address(External:=True)

                        If Not dict.Exists(key) Then
                            dict.Add key, nm
                        Else
                            Log_Warn key, _
                                "Mehrere Named Ranges zeigen auf dieselbe Zelle. Verwende ersten gefundenen Namen."
                        End If
                    End If
                End If
            End If
        End If
    Next nm

    Set BuildNamedRangeDictionary = dict
End Function


Sub CallJumpToInitialError()
    ' Aufruf der Funktion jump_to_first_precedent_error mit der aktiven Zelle als Ziel.
    jump_to_first_precedent_error True, ActiveCell
End Sub

Sub CallJumpToPrecedentError()
    ' Aufruf der Funktion jump_to_first_precedent_error mit der aktiven Zelle als Ziel.
    jump_to_first_precedent_error True, ActiveCell
End Sub


Public Function jump_to_first_precedent_error(Optional recursive As Boolean = False, Optional targetCell As Range = Nothing)
'very quick and dirty adaptation from te internet,

     ' written by Bill Manville
     ' With edits from PaulS
     ' this procedure  finds the  cells which are the direct precedents of the active cell
    Dim rLast As Range, iLinkNum As Integer, iArrowNum As Integer
    Dim stMsg As String
    Dim bNewArrow As Boolean
    Dim errorCell As Range
    Application.screenUpdating = False
    If targetCell Is Nothing Then
        Set rLast = ActiveCell
    Else
        Set rLast = targetCell
        End If
        
    rLast.ShowPrecedents
        
    iArrowNum = 1
    iLinkNum = 1
    bNewArrow = True
    Do
        Do
            Application.GoTo rLast
            On Error Resume Next
            ActiveCell.NavigateArrow TowardPrecedent:=True, ArrowNumber:=iArrowNum, LinkNumber:=iLinkNum
            If Err.Number > 0 Then Exit Do
            On Error GoTo 0
            If rLast.Address(External:=True) = ActiveCell.Address(External:=True) Then Exit Do
            bNewArrow = False
            If rLast.Worksheet.Parent.name = ActiveCell.Worksheet.Parent.name Then
                If rLast.Worksheet.name = ActiveCell.Parent.name Then
                     ' local
                    stMsg = stMsg & vbNewLine & Selection.Address
                    For Each cell In Selection.Cells
                        If IsError(cell) Then
                            Set errorCell = cell
                        End If
                    Next cell
                Else
                    stMsg = stMsg & vbNewLine & "'" & Selection.Parent.name & "'!" & Selection.Address
                    For Each cell In Selection.Cells
                        'MsgBox CStr(cell.Value2)
                        If IsError(cell) Then
                            Set errorCell = cell
                        End If
                    Next cell
                End If
            Else
                 ' external
                stMsg = stMsg & vbNewLine & Selection.Address(External:=True)
                For Each cell In Selection.Cells
                        If cell.Value2 Is Error Then
                            Set errorCell = cell
                        End If
                Next cell
            End If
            iLinkNum = iLinkNum + 1 ' try another  link
        Loop
        If bNewArrow Then Exit Do
        iLinkNum = 1
        bNewArrow = True
        iArrowNum = iArrowNum + 1 'try another arrow
    Loop
    
    'MsgBox "Precedents are" & stMsg
    rLast.Parent.ClearArrows
    'Application.Goto rLast
    
    If Not errorCell Is Nothing Then
        Application.GoTo Reference:=errorCell, Scroll:=True
        If Not rLast.Worksheet.name = errorCell.Worksheet.name Then
            MsgBox "Following error into sheet " & errorCell.Worksheet.name, title:="jump_to_first_precedent_error (PECK_Utility)"
            End If
        jump_to_first_precedent_error recursive:=True
        
    ElseIf errorCell Is Nothing And IsError(rLast) Then
        If recursive = False Then
            Application.Dialogs(xlDialogEvaluateFormula).Show
        Else
            MsgBox "Error traced to " & rLast.Worksheet.name & "!" & rLast.Address, title:="jump_to_first_precedent_error (PECK_Utility)"
        End If
    Else
        MsgBox "Cell " & rLast.Address & " does not contain errors", title:="jump_to_first_precedent_error"
    End If
    Exit Function
End Function



Sub ListUsedRanges()
    Dim ws As Worksheet
    Dim outputWS As Worksheet
    Dim outputRow As Integer
    Dim usedRangeAddress As String
    
    ' Check if the output worksheet exists and create it if it does not
    On Error Resume Next
    Set outputWS = ThisWorkbook.Worksheets("Used Ranges")
    If outputWS Is Nothing Then
        Set outputWS = ThisWorkbook.Worksheets.Add(after:=ThisWorkbook.Worksheets(ThisWorkbook.Worksheets.count))
        outputWS.name = "Used Ranges"
    End If
    On Error GoTo 0
    
    ' Set headers
    outputWS.Cells(1, 1).value = "Worksheet"
    outputWS.Cells(1, 2).value = "Used Range"
    
    outputRow = outputWS.Cells(outputWS.Rows.count, 1).End(xlUp).Row + 1
    
    ' Loop through each worksheet in the workbook
    For Each ws In ThisWorkbook.Worksheets
        ' Get the address of the used range
        If ws.UsedRange.Address = "$A$1" And IsEmpty(ws.Range("A1")) Then
            usedRangeAddress = "No data"
        Else
            usedRangeAddress = ws.UsedRange.Address
        End If
        
        ' Write the worksheet name and used range to the output sheet
        outputWS.Cells(outputRow, 1).value = ws.name
        outputWS.Cells(outputRow, 2).value = usedRangeAddress
        outputRow = outputRow + 1
    Next ws
    
    outputWS.Cells.EntireColumn.autofit
    
    MsgBox "Used ranges for all sheets have been listed in 'Used Ranges'.", vbInformation
End Sub


Sub ListSheetsWithSIMReferences()
    Dim ws As Worksheet, testWS As Worksheet
    Dim cell As Range
    Dim referenceCount As Long
    Dim outputWS As Worksheet, outputRow As Integer
    Dim sheetNames As Variant
    Dim sheetName As Variant
    
    ' Define the list of sheet names to go through
    sheetNames = Array("Mobilitätsregion", "ECars", "Bauteilkatalog", "Wetter", "EAW Input") ' Replace with your sheet names
    
    ' Check if the output worksheet exists and create it if it does not
    On Error Resume Next
    Set outputWS = ThisWorkbook.Worksheets("SIM References")
    If outputWS Is Nothing Then
        Set outputWS = ThisWorkbook.Worksheets.Add(after:=ThisWorkbook.Worksheets(ThisWorkbook.Worksheets.count))
        outputWS.name = "SIM References"
    End If
    On Error GoTo 0
    
    
    ' Set headers
    outputWS.Cells(1, 1).value = "Worksheet"
    outputWS.Cells(1, 2).value = "Address"
    outputWS.Cells(1, 3).value = "Formula"
    outputWS.Cells(1, 4).value = "Value"
    
    outputRow = outputWS.Cells(outputWS.Rows.count, 1).End(xlUp).Row + 1
    
    ' Set the worksheet to check references to
    Set testWS = ThisWorkbook.Sheets("SIM")
    
    ' Loop through each specified worksheet
    For Each sheetName In sheetNames
        Set ws = ThisWorkbook.Sheets(sheetName)
        If ws.name <> testWS.name Then
            referenceCount = 0 ' Reset counter for each sheet
            ' Check each cell in the used range of the worksheet
            For Each cell In ws.UsedRange
                If cell.HasFormula Then
                    ' Check if the formula references the "SIM" worksheet
                    If InStr(1, cell.Formula, testWS.name & "!", vbTextCompare) > 0 Then
                        outputWS.Cells(outputRow, 1).value = ws.name
                        outputWS.Cells(outputRow, 2).value = cell.Address
                        outputWS.Cells(outputRow, 3).value = "'" & cell.Formula2
                        outputWS.Cells(outputRow, 4).value = cell.Formula
                        outputRow = outputRow + 1
                    End If
                End If
            Next cell
        End If
    Next sheetName
    
    outputWS.Cells.EntireColumn.autofit
    
    MsgBox "Check completed. List of worksheets referencing 'SIM' has been compiled in 'SIM References'."
End Sub

Sub FindNamedRangeReferences()
    Dim ws As Worksheet
    Dim cell As Range
    Dim referenceCount As Long
    Dim outputWS As Worksheet, outputRow As Integer
    Dim sheetNames As Variant
    Dim sheetName As Variant
    Dim named_range_string As String
    
    ' Define the list of sheet names to go through
    sheetNames = Array("Mobilitätsregion", "ECars", "Bauteilkatalog", "Wetter", "EAW Input") ' Replace with your sheet names
    
    named_range_string = "sim_"
    
    ' Check if the output worksheet exists and create it if it does not
    On Error Resume Next
    Set outputWS = ThisWorkbook.Worksheets("Named Range References")
    If outputWS Is Nothing Then
        Set outputWS = ThisWorkbook.Worksheets.Add(after:=ThisWorkbook.Worksheets(ThisWorkbook.Worksheets.count))
        outputWS.name = "Named Range References"
    End If
    On Error GoTo 0

    
    ' Set headers
    outputWS.Cells(1, 1).value = "Worksheet"
    outputWS.Cells(1, 2).value = "Address"
    outputWS.Cells(1, 3).value = "Formula"
    outputWS.Cells(1, 4).value = "Value"

    
    outputRow = outputWS.Cells(outputWS.Rows.count, 1).End(xlUp).Row + 1
    ' Loop through each specified worksheet
    For Each sheetName In sheetNames
        Set ws = ThisWorkbook.Sheets(sheetName)
        referenceCount = 0 ' Reset counter for each sheet
        ' Check each cell in the used range of the worksheet
        For Each cell In ws.UsedRange
            If cell.HasFormula Then
                ' Check if the formula contains "sim_"
                If InStr(1, cell.Formula, named_range_string, vbTextCompare) > 0 Then
                    outputWS.Cells(outputRow, 1).value = ws.name
                    outputWS.Cells(outputRow, 2).value = ws.name & "!" & cell.Address
                    outputWS.Cells(outputRow, 3).value = "'" & cell.Formula2
                    outputWS.Cells(outputRow, 4).value = "=" & ws.name & "!" & cell.Address
                    outputRow = outputRow + 1
                    
                End If
            End If
        Next cell
    Next sheetName
    
    outputWS.Cells.EntireColumn.autofit
    
    MsgBox "Check completed. List of worksheets referencing named ranges has been compiled in 'Named Range References'.", vbInformation
End Sub



Public Function SanitizeFileName(ByVal s As String) As String
    Dim badChars As Variant
    Dim c As Variant
    
    badChars = Array("\", "/", ":", "*", "?", """", "'", "<", ">", "|")
    
    s = Trim$(s)
    
    For Each c In badChars
        s = Replace(s, c, "_")
    Next c
    
    ' Optional: collapse multiple underscores
    Do While InStr(s, "__") > 0
        s = Replace(s, "__", "_")
    Loop
    
    ' Optional: limit length (Windows max ~255 incl. path)
    If Len(s) > 120 Then
        s = Left$(s, 120)
    End If
    
    SanitizeFileName = s
End Function


