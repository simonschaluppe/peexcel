Option Explicit

Function CheckHeading(ws As Worksheet, headingCell As String, heading As String) As Boolean
    ' Prüft, ob Zelle den erwarteten Heading-Text (nach Trim) enthält
    On Error GoTo ErrHandler
    If Trim(CStr(ws.Range(headingCell).value)) = Trim(CStr(heading)) Then
        CheckHeading = True
    Else
        CheckHeading = False
    End If
    Exit Function
ErrHandler:
    CheckHeading = False
End Function

Function TestHeadings(ws As Worksheet) As Boolean
    On Error GoTo ErrHandler
    
    Dim bgfCheck As Boolean, gwpCheck As Boolean
    Dim fossilCheck As Boolean, biogenicCheck As Boolean
    
    bgfCheck = CheckHeading(ws, "J3", "BGF")
    gwpCheck = CheckHeading(ws, "CV3", "Geb GWP-total")
    fossilCheck = CheckHeading(ws, "CW3", "Geb GWP-fossil")
    biogenicCheck = CheckHeading(ws, "CX3", "Geb GWP-biogenic")

    TestHeadings = (bgfCheck And gwpCheck)
    Exit Function
ErrHandler:
    TestHeadings = False
End Function

Sub ImportCSV()
    Dim filePath As Variant
    Dim wbCSV As Workbook
    Dim wsCSV As Worksheet
    Dim wbPEQ As Workbook
    Dim targetWS As Worksheet
    
    Set wbPEQ = ActiveWorkbook

    ' Benutzer wählt CSV-Datei
    filePath = Application.GetOpenFilename("CSV Files (*.csv), *.csv")
    If VarType(filePath) = vbBoolean And filePath = False Then Exit Sub

    ' CSV mit OpenText öffnen und Semikolon als Trennzeichen erzwingen
    Application.screenUpdating = False
    Application.displayAlerts = False


    Workbooks.Open filePath, Local:=True

    Set wbCSV = ActiveWorkbook
    Set wsCSV = wbCSV.Sheets(1)
    
    ' Prüfen, ob es sich um die erwartete e2s-Datei handelt
    If TestHeadings(wsCSV) Then
        MsgBox "eco2soft data found!", vbInformation

        Set targetWS = wbPEQ.Sheets("e2s")
        ' Zielblatt vorher leeren (optional)
        targetWS.Cells.Clear

        ' Kopieren (inkl. Formatierungen) in Zielblatt A1
        wsCSV.UsedRange.Copy destination:=targetWS.Range("A1")
        
        wbCSV.Close

        MsgBox "CSV file imported successfully!", vbInformation
    Else
        MsgBox "Incorrect .csv file or formatting issue.", vbExclamation
    End If
End Sub

