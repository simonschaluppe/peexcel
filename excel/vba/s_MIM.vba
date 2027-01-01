  
Option Explicit

Private Sub Worksheet_Change(ByVal target As Range)
    HandlePresetSelectionChange Me, target, Array( _
        Array("preset_selection_mobility", "Presets_mobility_table") _
    )
End Sub



