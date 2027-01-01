Option Explicit

Private Sub Worksheet_Change(ByVal target As Range)
    HandlePresetSelectionChange Me, target, Array( _
        Array("preset_selection_cooling_modes", "Presets_cooling_modes_table"), _
        Array("preset_selection_cooling_system", "Presets_cooling_system_table"), _
        Array("preset_selection_cooling_emission_system", "Presets_emission_system_table"), _
        Array("preset_selection_cooling_period", "Presets_cooling_period_table") _
    )
End Sub
