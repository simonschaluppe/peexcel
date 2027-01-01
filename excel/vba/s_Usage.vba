  
Option Explicit

Private Sub Worksheet_Change(ByVal target As Range)
    HandlePresetSelectionChange Me, target, Array( _
        Array("preset_selection_plugloads", "Presets_plugloads_table") _
    )
End Sub








