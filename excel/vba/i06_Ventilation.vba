Option Explicit

Private Sub Worksheet_Change(ByVal target As Range)
    HandlePresetSelectionChange Me, target, Array( _
        Array("preset_selection_vent_modes", "Presets_vent_modes_table"), _
        Array("preset_selection_ventilation_system", "Presets_ventilation_system_table"), _
        Array("preset_selection_vent_night_modes", "Presets_vent_night_modes_table") _
    )
End Sub


