export const template = t => `  <div class="work">
    <div class="inputs">
      <div class="art">
        <svg id="ph-art" viewBox="0 0 400 251" role="img" aria-label="${t("Gebäudeskizze", "Building sketch")}" preserveAspectRatio="xMidYMid meet"></svg>
      </div>
      <div id="ph-caption" class="small"></div>
      <div class="fields">
        <div class="type">
          <label>${t("Gebäudetyp", "Building type")}<select id="ph-type"></select></label>
          <div class="levels"><span>${t("Geschosse", "Storeys")}</span><div id="ph-storeys" role="group" aria-label="${t("Geschosse", "Storeys")}"></div></div>
        </div>
        <label>${t("Bauzeit oder Gebäudehülle", "Construction period or envelope")}<select data-base="1"></select></label>
        <label>${t("Heizung", "Heating")}<select data-base="2"></select></label>
        <label>${t("Photovoltaik auf dem Dach", "Rooftop PV")}<select data-base="3"></select></label>
      </div>
      <div id="ph-guess" class="hint" hidden></div>
      <details id="ph-settings">
        <summary>${t("Weitere Annahmen", "Other assumptions")}</summary>
        <div class="fields extra">
          <label>${t("Wetterdatensatz", "Weather data")}<select data-base="5"></select></label>
          <label>${t("Speichermasse", "Thermal mass")}<select data-base="6"></select></label>
          <label>${t("Betriebsweise", "Operation")}<select data-base="4"></select></label>
        </div>
      </details>
      <div class="small" id="ph-assume"></div>
    </div>
    <section class="output" aria-label="${t("Auswertung", "Results")}">
      <div id="ph-compare">
        <h2>${t("Varianten vergleichen", "Compare variants")}</h2>
        <div class="modes" role="group" aria-label="${t("Vorschläge", "Suggested variants")}">
          <button type="button" data-mode="0">${t("Heizsysteme", "Heating systems")}</button>
          <button type="button" data-mode="1">${t("Dach-PV", "Rooftop PV")}</button>
          <button type="button" data-mode="2">${t("Kombinationen", "Combinations")}</button>
        </div>
        <div class="cmp headerline">
          <div>${t("Variante", "Variant")}</div>
          <div>${t("Primärenergiebilanz", "Primary energy balance")}<small>${t("kWh je m² NGF und Jahr", "kWh per m² NFA per year")}</small></div>
          <div>${t("THG-Bilanz", "GHG balance")}<small>${t("kg CO₂e je m² BGF · 2025–2075", "kg CO₂e per m² GFA · 2025–2075")}</small></div>
        </div>
        <div id="ph-rows" aria-live="polite"></div>
        <div id="ph-badges">
          <div class="level rated">
            <img id="ph-peq" alt="PEQ" width="51" height="50">
            <div><strong>${t("PEQ · Betrieb", "PEQ · Operation")}</strong><span id="ph-eligible"></span></div>
          </div>
          <div class="level unavailable">
            <div class="seals"><img id="ph-peqm" alt="PEQ+M" width="42" height="42"><img id="ph-knpeq" alt="KNPEQ" width="42" height="42"></div>
            <div><strong>${t("PEQ+M und KNPEQ", "PEQ+M and KNPEQ")}</strong><span>${t("Ohne Mobilität nicht bewertet", "Not assessed without mobility")}</span></div>
          </div>
        </div>
        <div class="small" id="ph-orient">${t("Ein positiver Wert liegt über dem PEQ-Ziel für den Betrieb. Das Referenzbudget von 320 kg CO₂e je m² BGF schließt Mobilität ein. In den angezeigten Emissionen fehlt dieser Beitrag.", "A positive value exceeds the PEQ target for operation. The reference budget of 320 kg CO₂e per m² GFA includes mobility. The displayed GHG balance excludes it.")}</div>
        <div class="small" id="ph-fw" hidden></div>
        <div id="ph-pack" class="small" hidden>${t("Die Dämmpakete verändern auch weitere Annahmen, etwa Lüftung und Sonnenschutz.", "Insulation packages can also change ventilation and solar shading assumptions.")}</div>
        <div id="ph-editor" hidden>
          <h3 id="ph-editor-title"></h3>
          <div class="fields">
            <label>${t("Gebäudehülle", "Envelope")}<select data-edit="1"></select></label>
            <label>${t("Heizung", "Heating")}<select data-edit="2"></select></label>
            <label>${t("Dach-PV", "Rooftop PV")}<select data-edit="3"></select></label>
            <label>${t("Betriebsweise", "Operation")}<select data-edit="4"></select></label>
          </div>
          <div id="ph-duplicate" role="alert" hidden>${t("Diese Variante gibt es bereits.", "This variant already exists.")}</div>
          <div class="actions">
            <button type="button" class="plain" id="ph-cancel">${t("Abbrechen", "Cancel")}</button>
            <button type="button" class="primary" id="ph-apply">${t("Übernehmen", "Apply")}</button>
          </div>
        </div>
        <div id="ph-controls">
          <details id="ph-more">
            <summary>${t("Bilanz und Kennwerte", "Balances and indicators")}</summary>
            <div class="numbers" id="ph-table"></div>
          </details>
          <div class="actions">
            <button type="button" class="primary" id="ph-next">${t("Kennwerte exportieren", "Export data")} <span aria-hidden="true">→</span></button>
          </div>
        </div>
      </div>
      <div id="ph-excel" hidden>
        <button type="button" id="ph-back" class="plain">${t("← Zum Vergleich", "← Back to comparison")}</button>
        <h2>${t("Welche Varianten möchtest du exportieren?", "Which variants would you like to export?")}</h2>
        <div id="ph-selection"></div>
        <div class="file">
          <div id="ph-count" aria-live="polite"></div>
          <button type="button" class="primary" id="ph-download">${t("CSV herunterladen", "Download CSV")}</button>
        </div>
        <p class="small">${t("Die CSV enthält Annahmen und Kennwerte für die Auswertung in Excel. Für den Import in PEXL brauchst du eine PEXL-Projektdatei.", "The CSV contains inputs and results for a spreadsheet. Importing projects into PEXL requires a PEXL project file.")}</p>
      </div>
    </section>
  </div>
  <section id="ph-reports" aria-label="${t("PEXL-Diagramme", "PEXL charts")}">
    <div class="reportHead">
      <h2>${t("Wie setzt sich die Bilanz zusammen?", "What contributes to the balance?")}</h2>
      <select id="ph-metric" aria-label="${t("PEXL-Bericht", "PEXL report")}"></select>
    </div>
    <div class="small" id="ph-description"></div>
    <div id="ph-plot" role="group" aria-label="${t("Interaktiver Variantenvergleich", "Interactive comparison")}"></div>
    <div id="ph-legend"></div>
    <details id="ph-info"><summary>${t("Bilanzgrenzen und Annahmen", "System boundaries and assumptions")}</summary>
      <div class="small">
        <p>${t("PEXL zieht vom Projektwert den Zielwert für das Modellgebäude ab. Die Geschoßflächenzahl geht in den Zielwert ein. Die Energiewerte beziehen sich auf die Nettogrundfläche (NGF), die Emissionen auf die Bruttogrundfläche (BGF).", "Primary energy is reported as the model’s project value minus its target. The target accounts for floor area ratio. Energy indicators refer to net floor area (NFA), emissions to gross floor area (GFA).")}</p>
        <p>${t("Die Emissionen umfassen die Referenzkonstruktion und den Betrieb. V7 setzt für alle Dämmpakete dieselben Emissionen der Baukonstruktion an. Für die Herstellung der Haustechnik ist null hinterlegt. Eine Sanierungsbilanz erfordert die tatsächlichen Bauteilmengen.", "Emissions include the reference construction and operation. V7 uses the same construction emissions for all insulation packages. Manufacturing emissions for building services are set to zero. A retrofit assessment requires the actual material quantities.")}</p>
        <p>${t("Der PV-Anteil bezeichnet die Modulfläche im Verhältnis zur Dachfläche. Beide Wetterdatensätze verwenden das Wiener Ost-West-Profil. Die Skizzen sind schematisch. V7 beruht auf PEXL 1.13.1_dev. Verwende für eine Deklaration die Projektdaten und die freigegebene Version.", "Roof coverage is the share of the roof occupied by PV modules. Both weather datasets use the east–west PV profile for Vienna. The sketches are schematic. V7 uses PEXL 1.13.1_dev. For a declaration, use project data and the approved release.")}</p>
      </div>
    </details>
  </section>
  <footer>
    <span id="ph-model"></span>
    <span>${t("V7 · Ohne Mobilität · Orientierung für die Planung", "V7 · Excludes mobility · For orientation only")}</span>
  </footer>
`;
