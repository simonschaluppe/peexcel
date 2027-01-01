Option Explicit

Private Sub Worksheet_Change(ByVal target As Range)

    HandlePresetSelectionChange Me, target, Array( _
        Array("preset_selection_heating_system", "Presets_heating_system_table"), _
        Array("preset_selection_heating_emission_system", "Presets_emission_system_table"), _
        Array("preset_selection_heating_period", "Presets_heating_period_table") _
    )

End Sub

