Option Explicit
Private Sub Worksheet_Change(ByVal target As Range)
    HandlePresetSelectionChange Me, target, Array( _
        Array("preset_selection_mobile_shading", "Presets_mobile_shading_table"), _
        Array("preset_selection_building_mass", "Presets_building_mass_table"), _
        Array("preset_selection_air_tightness", "Presets_air_tightness_table"), _
        Array("preset_selection_hulls", "Presets_hulls_table"), _
        Array("preset_selection_green_shading", "Presets_green_shading_table"), _
        Array("preset_selection_shading_geometry", "Presets_shading_geometry_table") _
    )
End Sub

