Private Sub Worksheet_Change(ByVal target As Range)
    HandlePresetSelectionChange Me, target, Array( _
        Array("start_selection_geometry", "Presets_geometry_table"), _
        Array("start_selection_renovation", "Presets_renovation_table"), _
        Array("start_selection_weather", "from LIST"), _
        Array("start_selection_hulls", "Presets_hulls_table"), _
        Array("start_selection_air_tightness", "Presets_air_tightness_table"), _
        Array("start_selection_shading_geometry", "Presets_shading_geometry_table"), _
        Array("start_selection_mobile_shading", "Presets_mobile_shading_table"), _
        Array("start_selection_building_mass", "Presets_building_mass_table"), _
        Array("start_selection_heating_system", "Presets_heating_system_table"), _
        Array("start_selection_heating_emission_system", "Presets_emission_system_table"), _
        Array("start_selection_cooling_modes", "Presets_cooling_modes_table"), _
        Array("start_selection_cooling_system", "Presets_cooling_system_table"), _
        Array("start_selection_dhw_system", "Presets_dhw_system_table"), _
        Array("start_selection_vent_modes", "Presets_vent_modes_table"), _
        Array("start_selection_ventilation_system", "Presets_ventilation_system_table"), _
        Array("start_selection_vent_night_modes", "Presets_vent_night_modes_table"), _
        Array("start_selection_flexibility_system", "Presets_flexibility_system_table"), _
        Array("start_selection_flexibility_thermal", "Presets_flexibility_thermal_table"), _
        Array("start_selection_battery_system", "Presets_battery_system_table"), _
        Array("start_selection_mobility", "Presets_mobility_table"), _
        Array("start_selection_construction_type", "Presets_construction_type_table"), _
        Array("start_selection_declaration_type", "Presets_declaration_type_table") _
    )
End Sub


