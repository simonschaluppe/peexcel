// IN/OUT key, balance side, CSS colour, labels (de/en). Order matches the report selector.
export const reports = [
  [
    ["PEI_el_plugloads", "Bedarf", "report-pei-el-plugloads", "Nutzerstrom", "User electricity"],
    ["PEI_el_hvac", "Bedarf", "report-pei-el-hvac", "HKLS-Strom", "HVAC & DHW electricity"],
    ["PEI_district_heating", "Bedarf", "report-pei-district-heating", "Fernwärme", "District heating"],
    ["PEI_natural_gas", "Bedarf", "report-pei-natural-gas", "Erdgas", "Natural gas"],
    ["PEI_biomass", "Bedarf", "report-pei-biomass", "Biomasse", "Biomass"],
    ["PEI_other", "Bedarf", "report-pei-other", "Sonstige Energieträger", "Other energy carriers"],
    ["PEI_cf_density_neg", "Bedarf", "report-pei-cf-density-neg", "Dichtekorrektur (Bedarf)", "Density adjustment (demand)"],
    ["PEI_sub_PV", "Deckung", "pv", "Lokale Erneuerbare (Netzstromäquivalent)", "Local renewables (grid equivalent)"],
    ["PEI_sub_flex", "Deckung", "flex", "Flexibilität (Netzstromäquivalent)", "Flexibility (grid equivalent)"],
    ["PEI_cf_density_pos", "Deckung", "report-pei-cf-density-pos", "Dichtekorrektur (Deckung)", "Density adjustment (supply)"]
  ],
  [
    ["GWP_ee_total_construction", "Baulich", "report-gwp-ee-total-construction", "Baukonstruktion", "Construction"],
    ["GWP_lc_OE_total", "Betrieblich", "report-gwp-lc-oe-total", "Betrieb", "Operation"],
    ["GWP_lc_total", "Balance Variable", "thg-text", "THG-Gesamtbilanz", "Total GHG emissions"]
  ],
  [
    ["QT", "Bedarf", "report-qt", "Transmissionswärmeverluste", "Transmission losses"],
    ["QV", "Bedarf", "report-qv", "Lüftungswärmeverluste", "Ventilation losses"],
    ["QC", "Bedarf", "kn-peq", "Kühlbedarf", "Cooling demand"],
    ["QS", "Deckung", "report-qs", "Solare Gewinne", "Solar gains"],
    ["QI", "Deckung", "report-qi", "Innere Wärmen", "Internal gains"],
    ["QH", "Deckung", "report-qh", "Heizwärmebedarf", "Space heating demand"]
  ],
  [
    ["EUI_plugAuxLight", "Bedarf", "report-eui-plugauxlight", "Nutzerstrom, Beleuchtung und Allgemeinstrom", "User electricity, lighting and communal services"],
    ["EUIh_el", "Bedarf", "report-euih-el", "Heizen", "Heating"],
    ["EUIc_el", "Bedarf", "kn-peq", "Kühlen", "Cooling"],
    ["EUIv_el", "Bedarf", "thg", "Lüftung", "Ventilation"],
    ["EUIdhw_el", "Bedarf", "report-euidhw-el", "Warmwasser", "Domestic hot water"],
    ["Grid_to_min", "Deckung", "netz", "Netzstrom ins Quartier", "Grid to district"],
    ["PV_total_direct", "Deckung", "pv", "PV-Direktnutzung", "Direct PV use"],
    ["PV_total_flex", "Deckung", "pv-flexibel", "PV für flexible Lasten", "PV for flexible loads"],
    ["PV_to_Egrid", "Deckung", "pv-einspeisung", "PV-Einspeisung", "PV export"],
    ["VRGrid_to_min", "Deckung", "report-vrgrid-to-min", "Flexible Direktdeckung", "Direct flexible grid supply"],
    ["VRGrid_to_flex", "Deckung", "report-vrgrid-to-flex", "Flexible Überdeckung", "Additional flexible grid supply"]
  ]
];
