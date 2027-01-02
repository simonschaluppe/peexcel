// The teaching extract contains complete SCEN rows. Only the scenario key is split.
(async () => {
  const panel = document.getElementById("studienplan");
  if (!panel) return;
  const en = document.documentElement.lang.startsWith("en");
  const t = (de, english) => en ? english : de;
  const source = document.querySelector("a[href$='GWB_5G-180.csv']");
  const element = (tag, text, parent) => {
    const node = document.createElement(tag);
    if (text) node.textContent = text;
    parent.append(node);
    return node;
  };
  const heating = {
    WP_Sole: t("Sole-WP", "Ground-source HP"),
    WP_Wasser: t("Grundwasser-WP", "Water-source HP"),
    WP_Luft: t("Luft-WP", "Air-source HP"),
    WP_Sole_fc: t("Sole-WP + Free Cooling", "Ground HP + free cooling"),
    FW_Wien: t("Fernwärme Wien", "District heat · Vienna"),
    FW_erneu: t("Erneuerbare Fernwärme", "Renewable district heat"),
    Bio: t("Biomasse", "Biomass"), Erdgas: t("Erdgas", "Gas"),
    Oel: t("Heizöl", "Oil"), Elektro: t("Elektroheizung", "Electric heating")
  };
  const dimensions = [
    [t("Baualter", "Construction period"), k => k.replace("-", "–")],
    [t("Systemkombination", "System combination"), k => heating[k]],
    [t("PV-Dachanteil", "PV roof coverage"), k => k.slice(2) + " %"],
    [t("Flexibilität", "Flexibility"), k => k === "Flex" ?
      t("PV und externes Signal", "PV and external signal") : t("Aus", "Off")]
  ];
  try {
    const res = await fetch(source.href);
    if (!res.ok) throw Error();
    const [header, ...lines] = (await res.text()).trimEnd().split(/\r?\n/);
    const rows = lines.map(line => {
      const [type, ...keys] = line.split(";", 1)[0].split("|");
      if (type !== "GWB_5G" || keys.length !== 4) throw Error();
      return {line, keys};
    });
    if (!header.startsWith("Scenario Name;") || rows.length !== 180) throw Error();
    const form = document.createElement("form");
    form.addEventListener("submit", e => e.preventDefault());
    const actions = element("div", "", form);
    actions.className = "py-schritte";
    const pilot = ["1960-79", "WP_Luft", "PV70"];
    for (const [n, label] of [[2,t("Testpaar","Test pair")],[6,t("Alle PV-Anteile","All PV shares")],
                              [180,t("Gesamte Serie","Full series")]]) {
      const btn = element("button", label, actions);
      btn.type = "button";
      btn.value = String(n);
      btn.addEventListener("click", () => select(n));
    }
    const groups = dimensions.map(([title, label], i) => {
      const field = element("fieldset", "", form);
      element("legend", title, field);
      return [...new Set(rows.map(r => r.keys[i]))].map(key => {
        const tag = element("label", "", field);
        const box = element("input", "", tag);
        box.type = "checkbox";
        box.value = key;
        element("span", label(key), tag);
        return box;
      });
    });
    const footer = element("div", "", form);
    footer.className = "py-auswahl";
    const result = element("output", "", footer);
    result.setAttribute("aria-live","polite");
    const save = element("button", t("Auswahl als CSV","Download CSV"), footer);
    save.type = "button";
    save.className = "btn btn-success";
    let selected = [];
    function matches(size, i, key) {
      return size === 180 || i === 3 || (size === 6 && i === 2) || pilot[i] === key;
    }
    function update() {
      const keys = groups.map(group => group.filter(box => box.checked).map(box => box.value));
      selected = rows.filter(r => r.keys.every((key, i) => keys[i].includes(key)));
      save.disabled = !selected.length;
      result.textContent = selected.length ?
        keys.map(k => k.length).join(" × ") + " = " + selected.length +
          (selected.length === 1 ? t(" Variante"," variant") : t(" Varianten"," variants")) :
        t("Je Gruppe mindestens einen Wert wählen.", "Select at least one value per group.");
      for (const b of actions.children) {
        b.setAttribute("aria-pressed", String(groups.every((g,i) =>
          g.every(box => box.checked === matches(Number(b.value), i, box.value)))));
      }
    }
    function select(size) {
      groups.forEach((g,i) => g.forEach(box => box.checked = matches(size, i, box.value)));
      update();
    }
    form.addEventListener("change", update);
    save.addEventListener("click", () => {
      if (!selected.length) return;
      const csv = [header, ...selected.map(r => r.line), ""].join("\r\n");
      const link = document.createElement("a");
      link.href = URL.createObjectURL(new Blob(["\uFEFF", csv], {type:"text/csv;charset=utf-8"}));
      link.download = "GWB_5G-SCEN.csv";
      link.click();
      setTimeout(() => URL.revokeObjectURL(link.href), 5000);
    });
    select(2);
    panel.replaceChildren(form);
  } catch {
    panel.textContent = t("Die interaktive Auswahl ist nicht verfügbar. Verwende die vollständige CSV unten.",
                          "Interactive selection is unavailable. Use the complete CSV below.");
  }
})();
