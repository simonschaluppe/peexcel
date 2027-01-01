Function GetPre_11_4_INBaseCols() As Variant
    GetPre_11_4_INBaseCols = Array( _
        "Icon", _
        "Name", _
        "Einheit", _
        "Kommentar", _
        "Type" _
    )
End Function

Function GetPre_11_4_OUTBaseCols() As Variant
    GetPre_11_4_OUTBaseCols = Array( _
        "Kategorie", _
        "Name", _
        "Einheit", _
        "Kommentar", _
        "Label", _
        "Bereich", _
        "Formel" _
    )
End Function

Function GetPythonMetaCols() As Variant
    GetPythonMetaCols = Array( _
        "var_name", "attr_name", _
        "icon", "label_de", "unit", "comment", _
        "source", "ka", _
        "domain", "measure", _
        "spatial_scope", "temporal_scope", _
        "entity_group", "entity_key" _
    )
End Function

Function GetINBaseCols() As Variant
    GetINBaseCols = Array( _
        "icon", "domain", "measure", "spatial_scope", "temporal_scope", _
        "entity_group", "entity_key", _
        "var_name", "ka", _
        "label_de", "unit", "comment" _
    )
End Function

Function GetSCHEMABaseCols() As Variant
    GetSCHEMABaseCols = Array( _
        "icon", "domain", "measure", "spatial_scope", "temporal_scope", _
        "entity_group", "entity_key", _
        "var_name", "ka", _
        "label_de", "unit", "comment", _
        "Formel" _
    )
End Function

Function GetOUTBaseCols() As Variant
    GetOUTBaseCols = Array( _
        "icon", "domain", "measure", "spatial_scope", "temporal_scope", _
        "entity_group", "entity_key", _
        "var_name", "ka", _
        "label_de", "unit" _
    )
End Function

Function GetIgnoredINCols() As Variant
    GetIgnoredINCols = JoinArraysUnique( _
        JoinArraysUnique(GetINBaseCols(), GetPythonMetaCols()), _
        GetPre_11_4_INBaseCols() _
    )
End Function

Function GetIgnoredOUTCols() As Variant
    GetIgnoredOUTCols = JoinArraysUnique( _
        JoinArraysUnique(GetOUTBaseCols(), GetPythonMetaCols()), _
        GetPre_11_4_OUTBaseCols() _
    )
End Function



Function GetSIMCols() As Variant
    GetSIMCols = Array( _
        "Ta", "rel_humidity", "Irr_nord", "Irr_east", "Irr_south", "Irr_west", "Irr_horizontal", "is_heating_period", "is_cooling_period", _
        "Qvinf_u", "Qvinf_c", "ACH_residential", "ACH_office", "ACH_edusec", "ACH_eduprim", "ACH_retfood", "ACH_retail", "ACH_otherusage", "ACH_mechvent_therm_u", _
        "ACH_mechvent_therm_c", "ACH_mechvent_u", "ACH_mechvent_c", "Qvmechvent_u", "Qvmechvent_c", "Qvwindow_u", "Qvwindow_c", "QT_u", "QT_c", _
        "QSwinter", "QSsummer", "QS_u_unshaded", "QS_c_unshaded", "QS_u", "QS_c", "QS", "QI_residential", "QI_office", "QI_edusec", "QI_eduprim", "QI_retfood", _
        "QI_retail", "QI_otherusage", "QI_u", "QI_c", "dT_heating_uncooled_min", "dT_heating_cooled_min", "dT_heating_uncooled_max", "dT_heating_cooled_max", _
        "Qh_to_room_min", "Qh_min_1el", "Qc_from_room_min", "Qc_min_1el", "Eh_min_1el", "Eh_min", "Ec_min_1el", "Ec_min", _
        "Ev_residential", "Ev_office", "Ev_edusec", "Ev_eduprim", "Ev_retfood", "Ev_retail", "Ev_otherusage", "Ev_min", "Eh_el1_flex_potential", "Eh_el3_flex_potential", _
        "Ec_el1_flex_potential", "Ec_el3_flex_potential", "PV_yield", "PV_to_Eh_min", "PV_to_Ec_min", "PV_to_Eh_flex_1el", "PV_to_Eh_flex_3el", "PV_to_Ec_flex_1el", _
        "PV_to_Ec_flex_3el", "VRGrid_to_Eh_min", "VRGrid_to_Ec_min", "VRGrid_to_Eh_flex_1el", "VRGrid_to_Eh_flex_3el", "VRGrid_to_Ec_flex_1el", "VRGrid_to_Ec_flex_3el", _
        "Grid_to_Eh_min", "Eh_flex_1el_final", "Eh_flex_3el_final", "Ec_flex_1el_final", "Ec_flex_3el_final", "Qh_min_excl_distr_losses", "Qh_total_final", _
        "Qh_u", "Qh_c", "Qheb_1el", "QH_distr_losses", "Eh_aux", "Night_schedule", "Night_use", "ACH_nightvent", "Qv_nightvent", "Qc_min_excl_losses", "QC_total_final", _
        "Qced_1el", "Qced_total", "Qc_distr_losses", "Ec_aux", "Ti_final_uncooled", "Ti_final_cooled", "cf_PEI_grid", "cf_GHG_grid", "GHG_plugloads" _
    )
End Function

Function GetSIMExportCols() As Collection
    Dim rng As Range, requested As Collection, result As New Collection
    Dim lo As ListObject
    Dim colName As Variant

    Set rng = ThisWorkbook.names("export_sim_cols").RefersToRange
    Set requested = RangeToCollection(rng)
    Set lo = getTable("SIM")

    For Each colName In requested
        result.Add CStr(colName)
    Next colName

    Set GetSIMExportCols = result
End Function

Function GetMonitoringCols() As Variant
    GetMonitoringCols = Array( _
        "Ta" _
    )
End Function


Option Explicit

Public Function SelectSIMExportCols() As Collection

    Dim frm As frmTimeSeriesPicker
    Set frm = New frmTimeSeriesPicker

    frm.Show vbModal

    Set SelectSIMExportCols = frm.selectedCols

    Unload frm
End Function


Public Function ResolveSIMExportSets( _
    ByVal selectedSets As Collection) As Collection

    Dim tbl As ListObject
    Dim col As ListColumn
    Dim result As New Collection

    Dim sets As Object
    Dim defaults As Object
    Dim defaultCols As Collection

    Dim v As Variant
    Dim domain As String
    Dim includeCol As Boolean

    Set tbl = getTable("SIM")

    Set sets = CreateObject("Scripting.Dictionary")
    sets.CompareMode = vbTextCompare

    Set defaults = CreateObject("Scripting.Dictionary")
    defaults.CompareMode = vbTextCompare

    For Each v In selectedSets
        sets(CStr(v)) = True
    Next v

    ' Existing default selection
    If sets.Exists("standard") Then
        Set defaultCols = GetSIMExportCols()

        For Each v In defaultCols
            defaults(CStr(v)) = True
        Next v
    End If

    For Each col In tbl.ListColumns

        domain = SIMColumnDomain(col)
        includeCol = False

        If sets.Exists("all") Then
            includeCol = True
        Else
            If defaults.Exists(col.name) Then
                includeCol = True
            End If

            If sets.Exists("weather") Then
                If DomainIn(domain, _
                    "Wetter", "Datum und Zeit") Then
                    includeCol = True
                End If
            End If

            If sets.Exists("thermal") Then
                If DomainIn(domain, _
                    "Heizwärmebedarf", "Kühlbedarf", _
                    "Warmwasser-Wärmebedarf", _
                    "Heizenergie", "Kühlenergie", _
                    "Warmwasser") Then

                    includeCol = True
                End If
            End If

            If sets.Exists("electricity") Then
                If DomainIn(domain, _
                    "Strom Mindestbedarfe", _
                    "Endenergie") Then

                    includeCol = True
                End If

                If InStr(1, domain, "Netzbezug", _
                    vbTextCompare) > 0 _
                   And InStr(1, domain, "Flexibler", _
                    vbTextCompare) = 0 _
                   And InStr(1, domain, "Kosten", _
                    vbTextCompare) = 0 Then

                    includeCol = True
                End If
            End If

            If sets.Exists("pv") Then
                If DomainIn(domain, "PV Nutzung") Then
                    includeCol = True
                End If
            End If

            If sets.Exists("flexibility") Then
                If DomainIn(domain, _
                    "Batterie", "Batterie Nutzung", _
                    "FLEX Speicher Potential", _
                    "Flexibler Netzbezug", _
                    "Vehicle-to-Building", _
                    "Speicherladung", _
                    "Zustände", "Regelung") Then

                    includeCol = True
                End If
            End If

            If sets.Exists("mobility") Then
                If DomainIn(domain, "E-Mobilität") Then
                    includeCol = True
                End If
            End If
        End If

        ' Zeitachsen für eine interpretierbare Ausgabe.
        If col.name = "h" Or col.name = "date" Then
            includeCol = True
        End If

        If includeCol Then result.Add col.name

    Next col

    Set ResolveSIMExportSets = result
End Function


Private Function SIMColumnDomain( _
    ByVal col As ListColumn) As String

    Dim v As Variant

    On Error GoTo Failed

    ' Same offset as existing SIM schema export.
    v = col.Range.Cells(1, 1).Offset(-22, 0). _
        MergeArea.Cells(1, 1).Value2

    If Not IsError(v) Then
        SIMColumnDomain = Trim$(CStr(v))
    End If

    Exit Function

Failed:
    SIMColumnDomain = vbNullString
End Function


Private Function DomainIn( _
    ByVal domain As String, _
    ParamArray patterns() As Variant) As Boolean

    Dim p As Variant

    For Each p In patterns
        If InStr(1, domain, CStr(p), _
            vbTextCompare) > 0 Then

            DomainIn = True
            Exit Function
        End If
    Next p
End Function


