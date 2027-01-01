
Option Explicit

' Öffnet den generischen Variantenauswahldialog.
'
' Rückgabe:
'   Collection: bestätigte Spaltennamen
'   Nothing:    Dialog abgebrochen
'
' Parameter:
'   preselected:   optionale Vorauswahl (Collection)
'   allowMultiple: True = Mehrfachauswahl
'   dialogTitle:   Fenstertitel
'
Public Function SelectScenarios( _
    Optional ByVal preselected As Variant, _
    Optional ByVal allowMultiple As Boolean = True, _
    Optional ByVal dialogTitle As String = "Varianten auswählen" _
) As Collection

    Dim picker As frmScenarioPicker
    Dim headers As Variant
    Dim initialSelection As Collection
    Dim errNumber As Long
    Dim errSource As String
    Dim errDescription As String

    On Error GoTo ErrHandler

    headers = GetVariantHeaders()

    If Not IsMissing(preselected) Then
        Set initialSelection = preselected
    End If

    Set picker = New frmScenarioPicker

    picker.Configure _
        headers, _
        initialSelection, _
        allowMultiple, _
        dialogTitle

    picker.Show vbModal

    If picker.Confirmed Then
        Set SelectScenarios = picker.SelectedColumns
    End If

    Unload picker
    Set picker = Nothing
    Exit Function

ErrHandler:
    errNumber = Err.Number
    errSource = Err.Source
    errDescription = Err.Description

    On Error Resume Next
    If Not picker Is Nothing Then Unload picker
    Set picker = Nothing
    On Error GoTo 0

    Err.Raise errNumber, errSource, errDescription
End Function


