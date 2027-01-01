Sub DeleteUnusedCustomStyles()
    Dim wb As Workbook
    Dim style As style
    Dim deletedStyles As Collection
    Dim logMessage As String
    
    Set wb = ThisWorkbook
    Set deletedStyles = New Collection

    Application.screenUpdating = False
    Application.StatusBar = "Scanning for unused custom styles..."

    On Error Resume Next
    ' Loop through all styles in the workbook
    For Each style In wb.Styles
        Application.StatusBar = "Processing style: " & style.name

        ' Skip built-in styles
        If Not style.BuiltIn Then
            ' Attempt to delete the style
            style.Delete
            If Err.Number = 0 Then
                ' If no error, log the deleted style
                deletedStyles.Add style.name
            Else
                ' Reset the error if the style is in use and can't be deleted
                Err.Clear
            End If
        End If
    Next style
    On Error GoTo 0

    Application.StatusBar = False
    Application.screenUpdating = True

    ' Prepare a summary log
    If deletedStyles.count > 0 Then
        logMessage = "The following unused custom styles were deleted:" & vbCrLf
        Dim styleName As Variant
        For Each styleName In deletedStyles
            logMessage = logMessage & "- " & styleName & vbCrLf
        Next styleName
    Else
        logMessage = "No unused custom styles were deleted."
    End If

    ' Show the summary log
    MsgBox logMessage, vbInformation, "Style Cleanup Complete"
End Sub

