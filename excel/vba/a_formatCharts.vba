
Sub Test_FormatAllCharts()
    FormatAllCharts (False)
End Sub

Sub FormatAllCharts(Optional ByVal ask_formatstring As Boolean = False)
    Dim Sheets As Variant
    Dim chObj As ChartObject
    Dim shName As Variant
    
    Dim fmtRng As Range
    Dim formatString As String
    
    '------------------------------------------------------------------
    ' 1) Get the named range "format_string_diagram_values"
    '------------------------------------------------------------------
    On Error Resume Next
    Set fmtRng = ThisWorkbook.names("format_string_diagram_values").RefersToRange
    On Error GoTo 0
    
    If fmtRng Is Nothing Then
        MsgBox "Named range 'format_string_diagram_values' was not found in this workbook.", vbExclamation
        Exit Sub
    End If
    
    '------------------------------------------------------------------
    ' 2) If requested, ask the user for a format string and store it
    '------------------------------------------------------------------
    If ask_formatstring Then
        formatString = InputBox( _
            prompt:="Bitte geben Sie das Zahlenformat für die Datenbeschriftungen ein:", _
            title:="Diagramm-Werteformat", _
            Default:=CStr(fmtRng.value))
        
        ' Cancel or empty -> abort
        If formatString = "" Then Exit Sub
        
        fmtRng.value = formatString
    Else
        formatString = CStr(fmtRng.value)
    End If
    
    '------------------------------------------------------------------
    ' 3) List of sheet names to process (adjust to your workbook)
    '------------------------------------------------------------------
    Sheets = Array(o_Results) '<< EDIT THESE NAMES, they are VBA objects, thats why (input sheets should have VBA name "i_...", output sheets "o_..."
    
    '---------------------------------------------------------------
    ' 4) Iterate sheets via code names
    '---------------------------------------------------------------
    For Each ws In Sheets
        
        If Not ws Is Nothing Then
            For Each chObj In ws.ChartObjects
                ' Only data-label formatting required:

                changeDataLabel chObj.Chart, formatString
                
                ' If you also want fonts/background, uncomment:
                'changeChartFonts chObj.Chart, "Calibri", 11
                'changeChartBackground chObj.Chart, RGB(230, 239, 243)
                
            Next chObj
        End If
        
        Set ws = Nothing
    Next ws
End Sub


Sub selectAllCharts()
    ActiveSheet.ChartObjects.Select
End Sub

Sub changeChartFonts(ch, fontName, fontSize)
    '--- change font and size
    ch.ChartArea.Format.TextFrame2.TextRange.Font.name = fontName
    ch.ChartArea.Format.TextFrame2.TextRange.Font.Size = fontSize

    Dim ax As Axis
    For Each ax In ch.Axes
        ax.HasTitle = True
        ax.AxisTitle.Format.TextFrame2.TextRange.Font.name = fontName
        ax.AxisTitle.Format.TextFrame2.TextRange.Font.Size = fontSize
    Next ax
    On Error GoTo 0
End Sub

Sub changeChartBackground(ch, color)
    ch.ChartArea.Format.Fill.ForeColor.RGB = color
End Sub


Sub changeDataLabel(ch As Chart, formatString As String)
    Dim s As Series
    
    For Each s In ch.SeriesCollection
        On Error Resume Next
        s.HasDataLabels = True
        s.DataLabels.NumberFormat = formatString
        On Error GoTo 0
    Next s
End Sub

Sub FormatActiveChart()

    Dim ch As Chart
    Dim fontName As String
    Dim fontSize As Integer
    Dim formatString As String
    
    fontName = "Calibri"
    fontSize = 11
    
    Set ch = ActiveChart
    If ch Is Nothing Then
        MsgBox ("Bitte wählen Sie ein Diagramm aus bevor Sie das Makro ausführen.")
        Exit Sub
    End If

    '--- change Font & Fontsize
    'Call changeChartFonts(ch, fontName, fontSize)
    
    '--- apply background color
    'Call changeChartBackground(ch, (RGB(230, 239, 243)))


    '--- apply data label formatting
    formatString = "0,0;" + ChrW(&H2212) + "0,0;;"
    Call changeDataLabel(ch, formatString)
       

End Sub

