Option Explicit

Private Sub Worksheet_Change(ByVal target As Range)
    HandlePresetSelectionChange Me, target, Array( _
        Array("preset_selection_dhw_demand", "Presets_dhw_demand_table"), _
        Array("preset_selection_dhw_system", "Presets_dhw_system_table") _
    )
End Sub





