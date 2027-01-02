// Gallery screenshot extras: a page (`on`, its file key), the state prepareShot() sets up (`extra`), the shot's
// file suffix and an optional wait in ms. Main.qml's shotList() numbers them after the pages, so a new page never
// collides with an extra.
//   import "shots.js" as Shots
//   Shots.extras.forEach(e => ...)
.pragma library

var extras = [
    { on: "feedback", extra: "dialog", file: "dialog" }, { on: "data", extra: "menu", file: "menu" },
    { on: "feedback", extra: "toasts", file: "toasts", wait: 700 }, { on: "controls", extra: "pink", file: "host-brand" },
    { on: "overview", extra: "chartHover", file: "chart-hover" }, { on: "brands", extra: "wall", file: "brand-wall" },
    { on: "topology", extra: "pin", file: "topology-hover" }, { on: "topology", extra: "fold", file: "topology-fold" },
    { on: "data", extra: "collapsed", file: "sidebar-collapsed" },
    { on: "player", extra: "tracks", file: "player-tracks", wait: 600 },
    { on: "island", extra: "menu", file: "island-menu" },
    { on: "notices", extra: "notices", file: "notices-live", wait: 600 },
    { on: "player", extra: "barPopup", file: "player-bar-episodes", wait: 600 },
    { on: "island", extra: "lyrics", file: "island-lyrics", wait: 600 },
    { on: "checks", extra: "flow", file: "checks-flowing", wait: 400 },
    { on: "preview", extra: "preview", file: "preview-open", wait: 500 },
    { on: "files", extra: "menu", file: "files-menu", wait: 300 },
    { on: "files", extra: "rename", file: "files-rename" },
    { on: "viewer", extra: "rename", file: "viewer-rename", wait: 400 },
    { on: "files", extra: "openWith", file: "files-open-with", wait: 500 },
    { on: "viewer", extra: "check", file: "viewer-check", wait: 400 },
    { on: "update", extra: "compare", file: "update-compare", wait: 400 },
    { on: "shell", extra: "workbench", file: "shell-workbench" },
    { on: "shell", extra: "palette", file: "shell-palette", wait: 300 },
    { on: "appearance", extra: "preset", file: "appearance-graphite" },
    { on: "appearance", extra: "compact", file: "appearance-compact" },
    { on: "layout", extra: "translucent", file: "layout-translucent" },
    { on: "palette", extra: "paletteQuery", file: "palette-query", wait: 300 },
    { on: "palette", extra: "paletteFiles", file: "palette-files", wait: 300 },
    { on: "inspector", extra: "inspectorFold", file: "inspector-fold" },
    { on: "settings", extra: "search", file: "settings-search" },
    { on: "settings", extra: "narrow", file: "settings-column", wait: 500 },
    { on: "appearance", extra: "picker", file: "appearance-picker", wait: 400 },
    { on: "appearance", extra: "editOther", file: "appearance-edit-other" },
    { on: "shell", extra: "shellDemos", file: "shell-demos", wait: 300 },
    { on: "shell", extra: "classic", file: "shell-classic" },
    { on: "overview", extra: "classic", file: "overview-classic" },
    { on: "shell", extra: "opaque", file: "shell-opaque" },
    { on: "shell", extra: "frosted", file: "shell-frosted" },
    { on: "shell", extra: "liquid", file: "shell-liquid" },
    { on: "liquid", extra: "lens", file: "liquid-lens" },
    { on: "liquid", extra: "liquid", file: "liquid-material" },
    { on: "feedback", extra: "sideToasts", file: "feedback-side-toasts", wait: 900 },
    { on: "feedback", extra: "ctxMenu", file: "feedback-context-menu", wait: 400 },
    { on: "charts", extra: "chartHover", file: "charts-hover" },
    { on: "charts", extra: "scroll1", file: "charts-2" }, { on: "charts", extra: "scroll2", file: "charts-3" },
    { on: "charts", extra: "scroll3", file: "charts-4" }, { on: "charts", extra: "scroll9", file: "charts-5" },
    // Frosted vs Liquid on a page with a toolbar (title actions, composer), the segmented controls, the palette and toasts
    { on: "replica", extra: "frosted", file: "replica-frosted" }, { on: "replica", extra: "liquid", file: "replica-liquid" },
    { on: "controls", extra: "frosted", file: "controls-frosted" }, { on: "controls", extra: "liquid", file: "controls-liquid" },
    { on: "shell", extra: "liquidPalette", file: "shell-palette-liquid", wait: 300 },
    { on: "feedback", extra: "liquidToasts", file: "toasts-liquid", wait: 700 },
    // the HX preset (Codex's default theme) on the toolbar page and the controls: tools/compare_codex.py measures them
    { on: "replica", extra: "codex", file: "replica-codex" }, { on: "controls", extra: "codex", file: "controls-codex" },
    // 特效: effects off (Codex-flat), a held button group / half-full hold button / water drops, and under Liquid Glass
    { on: "effects", extra: "fxFlat", file: "effects-flat" }, { on: "effects", extra: "fxHold", file: "effects-held" },
    { on: "effects", extra: "fxLiquid", file: "effects-liquid" },
    { on: "effects", extra: "scroll1", file: "effects-2" }, { on: "effects", extra: "scroll2", file: "effects-3" },
    // 交互过渡 with everything open: a submenu level, the search panel, the pill's chart, the toast list
    { on: "motion", extra: "motionOpen", file: "motion-open", wait: 900 },
    { on: "motion", extra: "motionOpen1", file: "motion-open-2", wait: 900 },
    { on: "motion", extra: "motionOpen2", file: "motion-open-3", wait: 900 },
    // SearchPicker: open below its chip (check on the current target, latency pills), upward from the window's bottom
    // with a query, and no match
    { on: "search-picker", extra: "searchPickerOpen", file: "search-picker-open", wait: 600 },
    { on: "search-picker", extra: "searchPickerUp", file: "search-picker-up", wait: 800 },
    { on: "search-picker", extra: "searchPickerEmpty", file: "search-picker-empty", wait: 800 },
    { on: "downloads", extra: "pin", file: "downloads-hover", wait: 400 },
    { on: "new-download", extra: "sizeSort", file: "new-download-largest-first", wait: 300 },
    { on: "controls", extra: "timePicker", file: "time-picker", wait: 300 },
    // HX-UI 2.33 tokens: the seed skin with its default seeds and with a near-grey accent (chart palette)
    { on: "tokens", extra: "seed0", file: "tokens-seed" },
    { on: "tokens", extra: "seed1", file: "tokens-seed-grey" },
    // HX-UI 2.33 material skins on the 皮肤 page
    { on: "skins", extra: "skin:quiet", file: "skins-quiet" },
    { on: "skins", extra: "skin:multica", file: "skins-multica" },
    // HX-UI 2.31 window material: AppWindow's inset sheet (flat, relief, solid; quiet on relief)
    { on: "skins", extra: "skin:default/flat", file: "shell-material-flat" },
    { on: "skins", extra: "skin:default/relief", file: "shell-material-relief" },
    { on: "skins", extra: "skin:default/solid", file: "shell-material-solid" },
    { on: "skins", extra: "skin:quiet/relief", file: "shell-material-quiet" },
    // OptionSelect open: groups with their labels and separator, the disabled option, the check on "" (全部邮件)
    { on: "toolbar", extra: "optionSelectOpen", file: "toolbar-option-select", wait: 400 },
    // Metric plain / sm, then scrolled to the Timeline with icon nodes, the time in a left column, compact
    { on: "metric-timeline", extra: "metricAlt", file: "metric-timeline-alt", wait: 300 }
];
