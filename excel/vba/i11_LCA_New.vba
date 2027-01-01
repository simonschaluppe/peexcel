Option Explicit


Private Sub Worksheet_Change(ByVal target As Range)
    HandlePresetSelectionChange Me, target, Array( _
        Array("preset_selection_geometry", "Presets_geometry_table"), _
        Array("preset_selection_construction_type", "Presets_construction_type_table") _
    )
End Sub








