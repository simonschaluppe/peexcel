Option Explicit

Private Sub Worksheet_Change(ByVal target As Range)
    HandlePresetSelectionChange Me, target, Array( _
        Array("preset_selection_flexibility_system", "Presets_flexibility_system_table"), _
        Array("preset_selection_flexibility_thermal", "Presets_flexibility_thermal_table"), _
        Array("preset_selection_battery_system", "Presets_battery_system_table") _
    )

End Sub


