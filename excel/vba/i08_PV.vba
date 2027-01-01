Option Explicit

Private Sub Worksheet_Change(ByVal target As Range)
    HandlePresetSelectionChange Me, target, Array( _
        Array("preset_selection_PV_system", "Presets_PV_system_table") _
    )
End Sub


