pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "Model.js" as Model

Item {
  id: root

  property var shell: null
  property var service: null
  property var manifest: null
  property bool closingFromHost: false
  property string selectedSlug: ""
  property string previewWallpaper: ""
  property string previewSlug: ""
  property string promptKind: ""
  property string promptFolderId: ""
  property string promptText: ""
  property bool folderMenuOpen: false
  property string folderActionId: ""
  property string addFolderId: ""
  property string addFolderName: ""
  property string addQuery: ""
  property var addDraft: []
  property string assignSlug: ""
  property var assignDraft: []
  property var scheduleExpandIds: []
  property bool confirmRemove: false
  property bool confirmBg: false
  property string confirmBgPath: ""
  property string bgDestMode: ""
  property string bgDestPath: ""
  property string bgDestQuery: ""
  property string confirmFolderId: ""
  property string confirmFolderName: ""
  property string mainView: "browse"
  property string draggingFolderId: ""
  property string dropBeforeId: ""
  property bool dropAtEnd: false
  property real dropLineY: -1
  property bool cycleFolderPickOpen: false
  property var schedulePickOpen: ({})
  property bool pickerOpen: false
  property string pickerFolderId: ""
  property int pickerIndex: 0
  property string timeDraft: ""
  property string timeDraftId: ""
  property string themePickRuleId: ""
  property string themePickQuery: ""
  property var scheduleViewIds: []
  property int scheduleCursor: -1
  property int scheduleField: 0
  property bool scheduleEditTime: false
  property string stickyFolderId: ""
  property real stickyHeaderY: 0
  property var stickyHeaderRow: null
  property string copyNotice: ""
  property string hoverColorKey: ""
  property bool previewUserPaused: false
  property bool previewUserForcePlay: false
  property bool previewPlayingIntro: false

  readonly property var svc: service
  readonly property alias strings: i18nStrings

  Commons.Translations {
    id: i18nStrings
    directory: Qt.resolvedUrl("i18n")
  }

  Connections {
    target: svc
    function onRequestPanelView(name) {
      if (name === "schedule" || name === "browse") root.mainView = name
    }
    function onThemeRenamed(from, to) {
      if (root.selectedSlug === from) root.selectedSlug = to
      root.previewWallpaper = ""
      root.closeBgDest()
      root.confirmBg = false
    }
    function onBackgroundRemoved(path) {
      if (root.previewWallpaper === path) root.previewWallpaper = ""
      root.confirmBg = false
      root.closeBgDest()
    }
    function onActionErrorChanged() {
      if (svc.actionError) root.copyNotice = ""
    }
  }
  readonly property var themes: svc ? svc.themes : []
  readonly property var rows: svc ? svc.rows : []
  readonly property var config: svc ? svc.config : Model.defaultConfig()
  readonly property var selected: {
    if (!svc || !selectedSlug) return null
    return Model.themeBySlug(svc.themes, selectedSlug)
  }
  readonly property var addThemeChoices: {
    var draft = root.addDraft || []
    var inDraft = {}
    for (var d = 0; d < draft.length; d++) inDraft[draft[d]] = true
    var q = root.addQuery
    var listed = []
    var rest = []
    var themes = root.themes || []
    for (var i = 0; i < themes.length; i++) {
      var t = themes[i]
      if (!t || !t.slug) continue
      if (!Model.fuzzyMatch(q, t.name, t.slug)) continue
      var row = {
        slug: t.slug,
        name: t.name || t.slug,
        source: t.source === "user" ? "User" : "Stock",
        checked: !!inDraft[t.slug]
      }
      if (row.checked) listed.push(row)
      else rest.push(row)
    }
    return listed.concat(rest)
  }
  readonly property var assignFolderChoices: {
    var draft = root.assignDraft || []
    var want = {}
    for (var d = 0; d < draft.length; d++) want[draft[d]] = true
    var folders = root.config.folders || []
    var out = []
    for (var i = 0; i < folders.length; i++) {
      out.push({
        id: folders[i].id,
        name: folders[i].name || folders[i].id,
        checked: !!want[folders[i].id]
      })
    }
    return out
  }
  readonly property color fg: Commons.Color.foreground
  readonly property color bg: Commons.Color.background
  readonly property color accent: Commons.Color.accent
  readonly property color muted: Util.alpha(Commons.Color.foreground, 0.62)
  readonly property string fontFamily: Style.font.family
  readonly property bool opened: window.visible

  function open(payloadJson) {
    closingFromHost = false
    var asPicker = false
    if (payloadJson) {
      try {
        var parsed = JSON.parse(String(payloadJson))
        if (parsed && parsed.picker) asPicker = true
      } catch (e) {}
    }
    if (!asPicker && String(payloadJson || "").indexOf("picker") >= 0) asPicker = true
    if (svc) svc.reloadCatalog()
    if (asPicker) {
      if (svc && typeof svc.openPicker === "function") svc.openPicker()
      return
    }
    if (svc && typeof svc.closePicker === "function") svc.closePicker()
    window.visible = true
    if (svc && svc.currentSlug && !selectedSlug) selectedSlug = svc.currentSlug
    Qt.callLater(function() { keyCatcher.forceActiveFocus() })
  }

  function focusMain() {
    keyCatcher.forceActiveFocus()
  }

  function close() {
    closingFromHost = true
    window.visible = false
    closingFromHost = false
  }

  function requestClose() {
    if (shell && typeof shell.hide === "function") shell.hide("io.github.calebhat.themebook")
    else window.visible = false
  }

  function selectOffset(delta) {
    var list = rows
    if (!list.length) return
    var idx = -1
    for (var i = 0; i < list.length; i++) {
      if (list[i].rowType === "theme" && list[i].slug === selectedSlug) { idx = i; break }
    }
    var j = idx
    while (true) {
      j += delta
      if (j < 0 || j >= list.length) return
      if (list[j].rowType === "theme") {
        selectedSlug = list[j].slug
        Qt.callLater(function() { root.revealSelected() })
        return
      }
    }
  }

  function selectedSection() {
    for (var i = 0; i < rows.length; i++) {
      if (rows[i].rowType === "theme" && rows[i].slug === selectedSlug) return rows[i].section
    }
    return ""
  }

  function previewPath() {
    var t = root.selected
    if (!t) return ""
    if (root.previewWallpaper && root.previewSlug === t.slug) return root.previewWallpaper
    if (svc && t.slug === svc.currentSlug && t.currentBackground) return t.currentBackground
    return t.preview || t.currentBackground || ""
  }

  function setPreviewWallpaper(path) {
    if (!root.selected || !path) return
    root.previewSlug = root.selected.slug
    root.previewWallpaper = path
    root.previewUserPaused = false
    root.previewUserForcePlay = false
    root.previewPlayingIntro = false
  }

  function stepBackground(delta) {
    var strip = root.backgroundStrip()
    if (!strip.length) return
    var cur = root.previewPath()
    var idx = -1
    for (var i = 0; i < strip.length; i++) {
      if (strip[i] === cur) { idx = i; break }
    }
    var next = idx < 0
      ? (delta > 0 ? 0 : strip.length - 1)
      : (idx + delta + strip.length) % strip.length
    root.setPreviewWallpaper(strip[next])
  }

  function toggleStarActiveBackground() {
    var bg = root.activeBackground()
    if (!bg || !svc || !root.selected) return
    svc.setDefaultWallpaper(root.selected.slug, bg)
  }

  function togglePreviewPlayback() {
    if (root.previewPlayingIntro) {
      root.previewPlayingIntro = false
      return
    }
    if (Style.duration(1) === 0) {
      root.previewUserForcePlay = !root.previewUserForcePlay
    } else {
      root.previewUserPaused = !root.previewUserPaused
    }
  }

  function togglePreviewIntro() {
    if (!root.introVideoPath(root.previewPath())) return
    root.previewPlayingIntro = !root.previewPlayingIntro
  }

  function activeBackground() {
    var path = root.previewPath()
    if (!path || !root.selected) return ""
    var bgs = root.selected.backgrounds || []
    for (var i = 0; i < bgs.length; i++) if (bgs[i] === path) return path
    return ""
  }

  function activeBackgroundOwned() {
    return Model.backgroundOwned(root.selected, root.activeBackground())
  }

  function backgroundStrip() {
    var t = root.selected
    if (!t) return []
    var out = []
    var seen = {}
    var bgs = t.backgrounds || []
    var app = t.appPreview || ""
    if (app) {
      var listed = false
      for (var i = 0; i < bgs.length; i++) if (bgs[i] === app) listed = true
      if (!listed) {
        out.push(app)
        seen[app] = true
      }
    }
    for (var j = 0; j < bgs.length; j++) {
      if (!bgs[j] || seen[bgs[j]]) continue
      seen[bgs[j]] = true
      out.push(bgs[j])
    }
    return out
  }

  function stripIsAppPreview(path) {
    var t = root.selected
    if (!t || !path || path !== t.appPreview) return false
    var bgs = t.backgrounds || []
    for (var i = 0; i < bgs.length; i++) if (bgs[i] === path) return false
    return true
  }

  readonly property var destinationRows: Model.destinationRows(root.themes, root.config, root.selectedSlug, root.bgDestQuery)

  function closeBgDest() {
    root.bgDestMode = ""
    root.bgDestPath = ""
    root.bgDestQuery = ""
  }

  onSelectedSlugChanged: {
    if (root.previewSlug !== root.selectedSlug) root.previewWallpaper = ""
    root.previewUserPaused = false
    root.previewUserForcePlay = false
    root.previewPlayingIntro = false
    root.copyNotice = ""
    root.hoverColorKey = ""
  }

  function applySelected() {
    if (root.folderMenuOpen || root.promptKind || root.confirmRemove || root.confirmBg || root.bgDestMode) return
    if (root.addFolderId.length || root.assignSlug.length) return
    if (svc && svc.pendingManualSlug) return
    if (selected && svc) {
      if (root.previewWallpaper && root.previewSlug === selected.slug && !root.stripIsAppPreview(root.previewWallpaper))
        svc.pendingBg = root.previewWallpaper
      svc.requestManualApply(selected.slug)
    }
  }

  function openAddModal(folderId) {
    if (!folderId || Model.isReservedSection(folderId)) return
    var folders = root.config.folders || []
    var name = "Folder"
    var slugs = []
    for (var i = 0; i < folders.length; i++) {
      if (folders[i].id === folderId) {
        name = folders[i].name || folderId
        slugs = (folders[i].themes || []).slice()
        break
      }
    }
    root.addFolderId = folderId
    root.addFolderName = name
    root.addDraft = slugs
    root.addQuery = ""
  }

  function closeAddModal() {
    root.addFolderId = ""
    root.addFolderName = ""
    root.addQuery = ""
    root.addDraft = []
    keyCatcher.forceActiveFocus()
  }

  function toggleAddDraft(slug) {
    if (!slug) return
    var next = (root.addDraft || []).slice()
    var i = next.indexOf(slug)
    if (i >= 0) next.splice(i, 1)
    else next.push(slug)
    root.addDraft = next
  }

  function saveAddModal() {
    if (svc && root.addFolderId) svc.setFolderThemes(root.addFolderId, root.addDraft)
    root.closeAddModal()
  }

  function openAssignModal(slug) {
    if (!slug) return
    root.folderMenuOpen = false
    root.assignSlug = slug
    root.assignDraft = Model.foldersForSlug(root.config, slug)
  }

  function closeAssignModal() {
    root.assignSlug = ""
    root.assignDraft = []
    keyCatcher.forceActiveFocus()
  }

  function toggleAssignDraft(folderId) {
    if (!folderId) return
    var next = (root.assignDraft || []).slice()
    var i = next.indexOf(folderId)
    if (i >= 0) next.splice(i, 1)
    else next.push(folderId)
    root.assignDraft = next
  }

  function saveAssignModal() {
    if (svc && root.assignSlug) svc.setThemeFolders(root.assignSlug, root.assignDraft)
    root.closeAssignModal()
  }

  function submitPrompt() {
    if (!svc || !root.promptKind) return
    var created = ""
    if (root.promptKind === "folder") created = svc.createFolder(root.promptText || "Folder")
    if (root.promptKind === "rename") svc.renameFolder(root.promptFolderId, root.promptText)
    if (root.promptKind === "theme" && root.selectedSlug) svc.renameTheme(root.selectedSlug, root.promptText)
    root.promptKind = ""
    if (created && root.assignSlug) {
      var draft = (root.assignDraft || []).slice()
      draft.push(created)
      root.assignDraft = draft
      keyCatcher.forceActiveFocus()
    } else if (created) {
      root.openAddModal(created)
    } else {
      keyCatcher.forceActiveFocus()
    }
  }

  function cancelPrompt() {
    root.promptKind = ""
    keyCatcher.forceActiveFocus()
  }

  function folderShowsInPicker(id) {
    var p = root.config.picker || {}
    if (id === "favorites") return p.includeFavorites !== false
    if (id === "recents") return p.includeRecents === true
    if (id === "added") return p.includeAdded === true
    if (id === "user") return p.includeUser !== false
    if (id === "stock") return p.includeStock !== false
    var folders = root.config.folders || []
    for (var i = 0; i < folders.length; i++)
      if (folders[i].id === id) return folders[i].inPicker === true
    return false
  }

  function commitTime(ruleId, text) {
    if (!svc) return
    var rule = null
    var rules = root.config.schedule.rules || []
    for (var i = 0; i < rules.length; i++) if (rules[i].id === ruleId) rule = rules[i]
    if (!rule) return
    var parsed = Model.parseClockTime(text, root.config.clock12, Model.hourIsPm(rule.time))
    if (!parsed) return
    svc.updateScheduleRule(ruleId, parsed, rule.theme, rule.enabled)
    root.timeDraftId = ""
  }

  function toggleRuleMeridiem(rule) {
    if (!svc || !rule) return
    svc.updateScheduleRule(rule.id, Model.applyMeridiem(rule.time, !Model.hourIsPm(rule.time)), rule.theme, rule.enabled)
  }

  function scheduleRuleById(id) {
    var rules = root.config.schedule.rules || []
    for (var i = 0; i < rules.length; i++) if (rules[i].id === id) return rules[i]
    return null
  }

  function loadScheduleOrder() {
    var rules = (root.config.schedule.rules || []).slice()
    rules.sort(function(a, b) { return Model.minutesOf(a.time) - Model.minutesOf(b.time) })
    var ids = []
    for (var i = 0; i < rules.length; i++) ids.push(rules[i].id)
    scheduleViewIds = ids
  }

  onMainViewChanged: {
    if (mainView === "schedule") {
      loadScheduleOrder()
      scheduleCursor = -1
      scheduleField = 0
      scheduleEditTime = false
      Qt.callLater(function() {
        keyCatcher.forceActiveFocus()
        Qt.callLater(function() { keyCatcher.forceActiveFocus() })
      })
    }
  }

  function scheduleFieldNames() {
    if (config.schedule.mode === "sun") return ["theme"]
    if (root.config.clock12) return ["time", "ampm", "theme", "on", "remove"]
    return ["time", "theme", "on", "remove"]
  }

  function scheduleRowCount() {
    if (config.schedule.mode === "sun") return 2
    if (config.schedule.mode === "off") return Math.max(1, root.scheduleViewIds.length + 1)
    return root.scheduleViewIds.length + 1
  }

  function scheduleFieldName() {
    var names = scheduleFieldNames()
    var i = scheduleField
    if (i < 0) i = 0
    if (i >= names.length) i = names.length - 1
    return names[i] || "theme"
  }

  function isSchedFocus(row, field) {
    if (root.scheduleCursor < 0) return false
    return root.mainView === "schedule" && root.scheduleCursor === row && root.scheduleFieldName() === field
  }

  function scheduleMoveRow(delta) {
    var n = scheduleRowCount()
    if (n <= 0) return
    scheduleEditTime = false
    if (scheduleCursor < 0) scheduleCursor = delta > 0 ? 0 : n - 1
    else scheduleCursor = (scheduleCursor + delta + n) % n
    keyCatcher.forceActiveFocus()
  }

  function scheduleMoveField(delta) {
    var names = scheduleFieldNames()
    if (!names.length) return
    scheduleEditTime = false
    if (scheduleCursor < 0) scheduleCursor = 0
    scheduleField = (scheduleField + delta + names.length) % names.length
    keyCatcher.forceActiveFocus()
  }

  function scheduleActivate() {
    if (config.schedule.mode === "sun") {
      var which = scheduleCursor === 0 ? "day" : "night"
      root.themePickRuleId = "sun-" + which
      return
    }
    var addRow = root.scheduleViewIds.length
    if (scheduleCursor === addRow || config.schedule.mode === "off") {
      if (!svc) return
      var slug = selectedSlug || (root.themes[0] ? root.themes[0].slug : "")
      if (!slug) return
      var id = svc.addScheduleRule("07:00", slug)
      svc.setSchedule({ mode: "rules" })
      var ids = root.scheduleViewIds.slice()
      ids.push(id)
      root.scheduleViewIds = ids
      scheduleCursor = ids.length - 1
      scheduleField = 0
      return
    }
    var rid = root.scheduleViewIds[scheduleCursor]
    var rule = root.scheduleRuleById(rid)
    if (!rule) return
    var field = scheduleFieldName()
    if (field === "time") {
      scheduleEditTime = true
    } else if (field === "ampm") {
      root.toggleRuleMeridiem(rule)
    } else if (field === "theme") {
      root.themePickRuleId = rid
    } else if (field === "on") {
      svc.updateScheduleRule(rule.id, rule.time, rule.theme, !rule.enabled)
    } else if (field === "remove") {
      svc.removeScheduleRule(rid)
      var next = []
      for (var i = 0; i < root.scheduleViewIds.length; i++)
        if (root.scheduleViewIds[i] !== rid) next.push(root.scheduleViewIds[i])
      root.scheduleViewIds = next
      if (scheduleCursor >= next.length) scheduleCursor = Math.max(0, next.length)
    }
  }

  function scheduleModeId() {
    return (root.config.schedule && root.config.schedule.mode) || "off"
  }

  function scheduleModeLabel() {
    var m = root.scheduleModeId()
    if (m === "rules") return "Timed Themes"
    if (m === "sun") return "Sunrise / sunset"
    if (m === "themes") return "Theme cycle"
    if (m === "wallpapers" || m === "cycle") return "Wallpaper cycle"
    return "Off"
  }

  function isCycleMode() {
    var m = root.scheduleModeId()
    return m === "themes" || m === "wallpapers" || m === "cycle"
  }

  function isScheduleExpanded(id) {
    var ids = root.scheduleExpandIds || []
    for (var i = 0; i < ids.length; i++) if (ids[i] === id) return true
    return false
  }

  function toggleScheduleExpand(id) {
    var ids = (root.scheduleExpandIds || []).slice()
    var at = -1
    for (var i = 0; i < ids.length; i++) if (ids[i] === id) at = i
    if (at >= 0) ids.splice(at, 1)
    else ids.push(id)
    root.scheduleExpandIds = ids
  }

  function scheduleExpandableIds() {
    if (config.schedule.mode === "sun") return ["sun-day", "sun-night"]
    if (config.schedule.mode === "rules") return (root.scheduleViewIds || []).slice()
    return []
  }

  function scheduleAllExpanded() {
    var all = root.scheduleExpandableIds()
    if (!all.length) return false
    for (var i = 0; i < all.length; i++)
      if (!root.isScheduleExpanded(all[i])) return false
    return true
  }

  function setScheduleExpandAll(open) {
    root.scheduleExpandIds = open ? root.scheduleExpandableIds() : []
  }

  function cycleScheduleMode() {
    if (!svc) return
    var mode = config.schedule.mode
    if (mode === "off") svc.setSchedule({ mode: "rules" })
    else if (mode === "rules") svc.setSchedule({ mode: svc.sunwaitAvailable ? "sun" : "themes" })
    else if (mode === "sun") svc.setSchedule({ mode: "themes" })
    else if (mode === "themes") svc.setSchedule({ mode: "wallpapers" })
    else svc.setSchedule({ mode: "off" })
    scheduleCursor = -1
    scheduleField = 0
  }

  function pickerSections() {
    return Model.pickerSections(root.config, root.themes)
  }

  function liveVideoPath(path) {
    return Model.liveVideoPath(root.selected, path)
  }

  function introVideoPath(path) {
    return Model.introVideoPath(root.selected, path)
  }

  function isAnimatedImage(path) {
    return Model.isAnimatedImagePath(path)
  }

  function isLiveBackground(path) {
    return Model.isAnimatedBackground(root.selected, path)
  }

  function livePoster(path) {
    var t = root.selected
    if (!t || !path) return ""
    if (Model.isLivePath(path)) return (t.backgroundPosters && t.backgroundPosters[path]) || ""
    return path
  }

  function scheduleTargetText(theme, folderId) {
    if (folderId) return Model.sectionDisplayName(root.config, folderId)
    if (theme === "__random_favorite__") return "Random favorite"
    var found = Model.themeBySlug(root.themes, theme)
    return found ? (found.name || found.slug) : "Choose…"
  }

  function schedulePickRows() {
    return Model.scheduleTargetRows(root.config, root.themes, root.themePickQuery, root.schedulePickOpen)
  }

  function toggleSchedulePickFolder(id) {
    var next = {}
    var cur = root.schedulePickOpen || {}
    for (var key in cur) next[key] = !!cur[key]
    next[id] = !next[id]
    root.schedulePickOpen = next
  }

  function applySchedulePick(kind, slug, folderId) {
    if (!svc || !root.themePickRuleId) return
    var id = root.themePickRuleId
    if (id === "sun-day") {
      if (kind === "folder") svc.setSchedule({ dayFolderId: folderId })
      else svc.setSchedule({ day: slug })
    } else if (id === "sun-night") {
      if (kind === "folder") svc.setSchedule({ nightFolderId: folderId })
      else svc.setSchedule({ night: slug })
    } else {
      var rules = root.config.schedule.rules || []
      for (var i = 0; i < rules.length; i++) {
        if (rules[i].id !== id) continue
        if (kind === "folder")
          svc.updateScheduleRule(rules[i].id, rules[i].time, "", rules[i].enabled, { folderId: folderId })
        else
          svc.updateScheduleRule(rules[i].id, rules[i].time, slug, rules[i].enabled)
        break
      }
    }
    root.themePickRuleId = ""
  }

  onThemePickRuleIdChanged: {
    if (!root.themePickRuleId.length) return
    root.themePickQuery = ""
    var open = {}
    var folders = Model.scheduleFolderChoices(root.config)
    for (var i = 0; i < folders.length; i++)
      open[folders[i].id] = !Model.isCollapsed(root.config, folders[i].id)
    root.schedulePickOpen = open
  }

  function clearDropPreview() {
    root.dropBeforeId = ""
    root.dropAtEnd = false
    root.dropLineY = -1
  }

  function sectionHeaderLayout() {
    var headers = []
    var y = 0
    var sp = themeList ? themeList.spacing : 0
    for (var i = 0; i < rows.length; i++) {
      var row = rows[i]
      var h = row.rowType === "header" ? Style.space(36) : Style.space(64)
      if (row.rowType === "header")
        headers.push({ id: row.id, top: y, bottom: y + h, row: row })
      y += h + sp
    }
    return headers
  }

  onRowsChanged: Qt.callLater(function() {
    if (!themeList) return
    var maxY = Math.max(0, themeList.contentHeight - themeList.height)
    themeList.contentY = Math.max(0, Math.min(maxY, themeList.wantedY))
    root.updateStickyHeader()
  })

  function updateStickyHeader() {
    var want = ""
    if (themeList && rows.length) {
      var cy = Math.max(0, themeList.contentY - (themeList.originY || 0))
      var headers = root.sectionHeaderLayout()
      for (var i = 0; i < headers.length; i++) {
        if (headers[i].top <= cy + 8) want = headers[i].id
        else break
      }
      if (!want && headers.length) want = headers[0].id
    }
    if (want !== root.stickyFolderId) root.stickyFolderId = want
  }

  function folderHeaderLayout() {
    var headers = []
    var y = 0
    var sp = themeList ? themeList.spacing : 0
    for (var i = 0; i < rows.length; i++) {
      var row = rows[i]
      var h = row.rowType === "header" ? Style.space(36) : Style.space(64)
      if (row.rowType === "header" && Model.isReorderableSection(row.id))
        headers.push({ id: row.id, top: y, bottom: y + h })
      y += h + sp
    }
    return headers
  }

  function contentYFromPointer(item, mouseY) {
    if (!themeList || !item) return -1
    var p = item.mapToItem(themeList, 0, mouseY)
    return p.y + themeList.contentY
  }

  function updateDropTarget(item, mouseY) {
    root.dropBeforeId = ""
    root.dropAtEnd = false
    root.dropLineY = -1
    if (!themeList || !item || !root.draggingFolderId) return
    var y = root.contentYFromPointer(item, mouseY)
    var headers = root.folderHeaderLayout()
    if (!headers.length || y < 0) return

    var gaps = []
    for (var i = 0; i < headers.length; i++) {
      if (headers[i].id === root.draggingFolderId) continue
      gaps.push({ beforeId: headers[i].id, atEnd: false, y: headers[i].top })
    }
    var last = headers[headers.length - 1]
    if (last.id !== root.draggingFolderId)
      gaps.push({ beforeId: "", atEnd: true, y: last.bottom })
    else if (headers.length >= 2)
      gaps.push({ beforeId: "", atEnd: true, y: headers[headers.length - 2].bottom })
    if (!gaps.length) return

    var best = gaps[0]
    var bestDist = Math.abs(y - gaps[0].y)
    for (var g = 1; g < gaps.length; g++) {
      var dist = Math.abs(y - gaps[g].y)
      if (dist < bestDist) {
        bestDist = dist
        best = gaps[g]
      }
    }
    root.dropBeforeId = best.beforeId
    root.dropAtEnd = best.atEnd === true
    root.dropLineY = best.y
  }

  function dropFolder(fromId, item, mouseY) {
    if (!svc || !fromId || !item) return
    root.updateDropTarget(item, mouseY)
    var before = root.dropBeforeId
    var atEnd = root.dropAtEnd
    root.draggingFolderId = ""
    root.clearDropPreview()
    if (!before && !atEnd) return
    svc.moveSectionInsert(fromId, before, atEnd)
  }

  function copyToClipboard(text, notice) {
    var value = String(text || "")
    if (!value) return
    Quickshell.execDetached(["wl-copy", "--", value])
    root.copyNotice = notice || "Copied"
    copyNoticeClear.restart()
  }

  function hoverColorHint() {
    if (!root.selected) return ""
    var key = root.hoverColorKey
    if (key) {
      var hex = Model.normalizeHex(root.selected.colors ? root.selected.colors[key] : "")
      if (hex) return key + "  " + hex
    }
    return "Click a color to copy its hex"
  }

  function copySelectedPalette() {
    if (!root.selected) return
    var text = Model.paletteText(root.selected.colors)
    if (!text) return
    root.copyToClipboard(text, "Copied palette")
  }

  function folderActMenuOpensUp(btn, popH) {
    if (!themeList || !btn) return false
    var h = Number(popH) || 0
    if (h <= 0) h = Style.space(28) * 2 + Style.space(2) + Style.space(12)
    var gap = Style.space(4)
    var p = btn.mapToItem(themeList, 0, btn.height)
    return p.y + gap + h > themeList.height
  }

  function revealSelected() {
    if (!themeList) return
    var y = 0
    var sp = themeList.spacing
    for (var i = 0; i < rows.length; i++) {
      var row = rows[i]
      var h = row.rowType === "header" ? Style.space(36) : Style.space(64)
      if (row.rowType === "theme" && row.slug === selectedSlug) {
        var maxY = Math.max(0, themeList.contentHeight - themeList.height)
        var cy = themeList.contentY
        if (y < cy) {
          themeList.contentY = y
          themeList.wantedY = y
        } else if (y + h > cy + themeList.height) {
          var nextY = Math.min(maxY, y + h - themeList.height)
          themeList.contentY = nextY
          themeList.wantedY = nextY
        }
        return
      }
      y += h + sp
    }
  }



  Timer {
    id: copyNoticeClear
    interval: 1800
    onTriggered: root.copyNotice = ""
  }

  FloatingWindow {
    id: window
    title: "ThemeBook"
    color: root.bg
    implicitWidth: 1040
    implicitHeight: 760
    minimumSize: Qt.size(820, 560)
    visible: false

    onVisibleChanged: {
      if (root.svc) root.svc.panelOpen = visible
      // Initial visible:false must not hide() — that unloads the panel
      // before open() can map the window, leaving exclusive-focus overlays.
      if (visible || root.closingFromHost) return
      if (root.shell && typeof root.shell.hide === "function")
        root.shell.hide("io.github.calebhat.themebook")
    }

    FocusScope {
      id: keyCatcher
      anchors.fill: parent
      focus: true

      Keys.onPressed: function(event) {
        if (svc && svc.updateOpen) {
          if (event.key === Qt.Key_Escape) {
            if (svc.updateRunning) svc.cancelGitUpdate()
            else svc.closeGitUpdate()
            event.accepted = true
          }
          return
        }
        if (svc && svc.pendingManualSlug) {
          if (event.key === Qt.Key_Escape) { svc.cancelManualApply(); event.accepted = true }
          else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { svc.confirmManualApply(); event.accepted = true }
          return
        }
        if (root.confirmRemove) {
          if (event.key === Qt.Key_Escape) { root.confirmRemove = false; event.accepted = true }
          else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (svc && selectedSlug) svc.removeTheme(selectedSlug)
            root.confirmRemove = false
            event.accepted = true
          }
          return
        }
        if (root.confirmBg) {
          if (event.key === Qt.Key_Escape) { root.confirmBg = false; event.accepted = true }
          else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            if (svc && root.selectedSlug && root.confirmBgPath) svc.deleteBackground(root.selectedSlug, root.confirmBgPath)
            root.confirmBg = false
            event.accepted = true
          }
          return
        }
        if (root.bgDestMode.length > 0) {
          if (event.key === Qt.Key_Escape) { root.closeBgDest(); event.accepted = true }
          return
        }
        if (root.themePickRuleId.length > 0) {
          if (event.key === Qt.Key_Escape) { root.themePickRuleId = ""; event.accepted = true }
          return
        }
        if (root.cycleFolderPickOpen) {
          if (event.key === Qt.Key_Escape) { root.cycleFolderPickOpen = false; event.accepted = true }
          return
        }
        if (event.key === Qt.Key_U && !(event.modifiers & Qt.ShiftModifier)) {
          if (svc) svc.updateGitThemes()
          event.accepted = true
          return
        }
        if (root.mainView === "schedule") {
          if (root.scheduleEditTime) {
            if (event.key === Qt.Key_Escape) {
              root.scheduleEditTime = false
              keyCatcher.forceActiveFocus()
              event.accepted = true
            }
            return
          }
          if (event.key === Qt.Key_Escape) { root.mainView = "browse"; event.accepted = true }
          else if (event.key === Qt.Key_Tab) { root.cycleScheduleMode(); event.accepted = true }
          else if (event.key === Qt.Key_C) {
            if (svc) svc.setClock12(!root.config.clock12)
            event.accepted = true
          }
          else if (event.key === Qt.Key_Down || event.key === Qt.Key_J) { root.scheduleMoveRow(1); event.accepted = true }
          else if (event.key === Qt.Key_Up || event.key === Qt.Key_K) { root.scheduleMoveRow(-1); event.accepted = true }
          else if (event.key === Qt.Key_Left) { root.scheduleMoveField(-1); event.accepted = true }
          else if (event.key === Qt.Key_Right) { root.scheduleMoveField(1); event.accepted = true }
          else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { root.scheduleActivate(); event.accepted = true }
          else if (event.key === Qt.Key_A || event.key === Qt.Key_N) {
            root.scheduleCursor = root.scheduleViewIds.length
            root.scheduleField = 0
            root.scheduleActivate()
            event.accepted = true
          }
          return
        }
        if (root.promptKind) {
          if (event.key === Qt.Key_Escape) { root.cancelPrompt(); event.accepted = true }
          else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
            root.submitPrompt()
            event.accepted = true
          }
          return
        }
        if (root.addFolderId.length) {
          if (event.key === Qt.Key_Escape) { root.closeAddModal(); event.accepted = true }
          else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { root.saveAddModal(); event.accepted = true }
          return
        }
        if (root.assignSlug.length) {
          if (event.key === Qt.Key_Escape) { root.closeAssignModal(); event.accepted = true }
          else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { root.saveAssignModal(); event.accepted = true }
          return
        }
        if (root.folderActionId.length) {
          if (event.key === Qt.Key_Escape) { root.folderActionId = ""; event.accepted = true }
          return
        }
        if (root.folderMenuOpen) {
          if (event.key === Qt.Key_Escape) { root.folderMenuOpen = false; event.accepted = true }
          return
        }
        if (searchField.activeFocus && event.key !== Qt.Key_Escape && event.key !== Qt.Key_Down && event.key !== Qt.Key_Up) {
          return
        }
        if (searchField.activeFocus && event.key === Qt.Key_Escape) {
          searchField.focus = false
          keyCatcher.forceActiveFocus()
          event.accepted = true
          return
        }
        var shift = event.modifiers & Qt.ShiftModifier
        if (event.key === Qt.Key_Escape) { root.requestClose(); event.accepted = true }
        else if (event.key === Qt.Key_Slash) { searchField.forceActiveFocus(); event.accepted = true }
        else if (shift && (event.key === Qt.Key_Up || event.key === Qt.Key_K)) {
          if (svc && selectedSlug) svc.reorder(root.selectedSection(), selectedSlug, -1)
          event.accepted = true
        }
        else if (shift && (event.key === Qt.Key_Down || event.key === Qt.Key_J)) {
          if (svc && selectedSlug) svc.reorder(root.selectedSection(), selectedSlug, 1)
          event.accepted = true
        }
        else if (shift && event.key === Qt.Key_Left) {
          if (svc) svc.moveFolder(root.selectedSection(), -1)
          event.accepted = true
        }
        else if (shift && event.key === Qt.Key_Right) {
          if (svc) svc.moveFolder(root.selectedSection(), 1)
          event.accepted = true
        }
        else if (event.key === Qt.Key_BracketLeft || (!shift && event.key === Qt.Key_Left)) {
          root.stepBackground(-1)
          event.accepted = true
        }
        else if (event.key === Qt.Key_BracketRight || (!shift && event.key === Qt.Key_Right)) {
          root.stepBackground(1)
          event.accepted = true
        }
        else if (event.key === Qt.Key_S) {
          root.toggleStarActiveBackground()
          event.accepted = true
        }
        else if (event.key === Qt.Key_Space) {
          var p = root.previewPath()
          if (root.isLiveBackground(p) || root.introVideoPath(p)) {
            root.togglePreviewPlayback()
            event.accepted = true
          }
        }
        else if (event.key === Qt.Key_Down || event.key === Qt.Key_J) { root.selectOffset(1); event.accepted = true }
        else if (event.key === Qt.Key_Up || event.key === Qt.Key_K) { root.selectOffset(-1); event.accepted = true }
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) { root.applySelected(); event.accepted = true }
        else if (event.key === Qt.Key_F) { if (svc && selectedSlug) svc.toggleFavorite(selectedSlug); event.accepted = true }
        else if (event.key === Qt.Key_H) { if (svc && selectedSlug) svc.toggleHidden(selectedSlug); event.accepted = true }
        else if (event.key === Qt.Key_Delete) {
          if (svc && Model.canDeleteFromOs(root.selected, svc.currentSlug)) root.confirmRemove = true
          event.accepted = true
        }
        else if (event.key === Qt.Key_E) { if (svc && root.selected) svc.openAether(root.selected); event.accepted = true }
        else if (event.key === Qt.Key_N) {
          root.promptKind = "folder"
          root.promptText = ""
          event.accepted = true
        }
        else if (event.key === Qt.Key_F5 || ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_R)) {
          if (svc) svc.reloadCatalog()
          root.copyNotice = i18nStrings.t("notice.refreshed")
          copyNoticeClear.restart()
          event.accepted = true
        }
        else if (event.key === Qt.Key_R) {
          if (svc) svc.randomFavorite()
          event.accepted = true
        }
      }

      ColumnLayout {
        anchors.fill: parent
        anchors.margins: Style.space(16)
        spacing: Style.space(10)

        RowLayout {
          Layout.fillWidth: true
          spacing: Style.space(10)

          Text {
            textFormat: Text.PlainText
            text: "ThemeBook"
            color: root.fg
            font.family: root.fontFamily
            font.pixelSize: Style.font.title
            font.bold: true
          }

          TextField {
            id: searchField
            Layout.fillWidth: true
            Layout.minimumWidth: Style.space(120)
            Layout.preferredWidth: Style.space(200)
            Layout.maximumWidth: Style.space(280)
            placeholderText: "Search themes"
            focus: false
            color: root.fg
            font.family: root.fontFamily
            background: Rectangle {
              color: Util.alpha(root.fg, 0.06)
              radius: Style.cornerRadius
              border.width: 1
              border.color: Util.alpha(root.fg, 0.12)
            }
            onTextChanged: if (svc) svc.query = text
            Keys.onEscapePressed: {
              focus = false
              keyCatcher.forceActiveFocus()
            }
          }

          Text {
            textFormat: Text.PlainText
            text: svc && svc.currentSlug ? ("Current: " + (Model.themeBySlug(root.themes, svc.currentSlug) || { name: svc.currentSlug }).name) : ""
            color: root.accent
            font.family: root.fontFamily
            font.pixelSize: Style.font.bodySmall
            elide: Text.ElideRight
            Layout.maximumWidth: Style.space(200)
          }

          Rectangle {
            id: schedBtnBox
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: schedRow.implicitWidth
            implicitHeight: Style.space(26)
            Layout.preferredWidth: implicitWidth
            Layout.preferredHeight: implicitHeight
            Layout.minimumWidth: implicitWidth
            radius: Style.cornerRadius
            color: Model.isScheduleActive(root.config)
              ? Util.alpha(root.accent, 0.32)
              : (root.mainView === "schedule" ? Util.alpha(root.fg, 0.10) : Util.alpha(root.fg, 0.06))
            border.width: Model.isScheduleActive(root.config) ? 1 : 0
            border.color: root.accent
            Row {
              id: schedRow
              height: parent.height
              spacing: Style.space(6)
              Item { width: Style.space(8); height: 1 }
              Text {
                textFormat: Text.PlainText
                id: schedBtn
                anchors.verticalCenter: parent.verticalCenter
                text: root.mainView === "schedule" ? "Themes" : "Schedule"
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }
              Rectangle {
                id: scheduleOnBadge
                visible: Model.isScheduleActive(root.config) && root.mainView !== "schedule"
                anchors.verticalCenter: parent.verticalCenter
                width: visible ? onLab.implicitWidth + Style.space(10) : 0
                height: Style.space(16)
                radius: Style.cornerRadius
                color: root.accent
                Text {
                  textFormat: Text.PlainText
                  id: onLab
                  anchors.centerIn: parent
                  text: "On"
                  color: root.bg
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                  font.bold: true
                }
              }
              Item { width: Style.space(8); height: 1 }
            }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: root.mainView = root.mainView === "schedule" ? "browse" : "schedule"
            }
          }

          Rectangle {
            Layout.alignment: Qt.AlignVCenter
            implicitWidth: updateGitLab.implicitWidth + Style.space(16)
            implicitHeight: Style.space(26)
            radius: Style.cornerRadius
            color: (svc && svc.updateRunning)
              ? Util.alpha(root.accent, 0.32)
              : Util.alpha(root.fg, 0.06)
            border.width: (svc && svc.updateOpen) ? 1 : 0
            border.color: root.accent
            Text {
              textFormat: Text.PlainText
              id: updateGitLab
              anchors.centerIn: parent
              text: (svc && svc.updateRunning) ? "Checking…" : "Check git themes"
              color: root.fg
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: if (svc) svc.updateGitThemes()
            }
          }

        }

        Item {
          Layout.fillWidth: true
          Layout.fillHeight: true

          ColumnLayout {
            id: browsePane
            anchors.fill: parent
            visible: root.mainView === "browse"
            spacing: Style.space(10)

        Rectangle {
          visible: Model.isScheduleActive(root.config)
          Layout.fillWidth: true
          implicitHeight: schedBannerLab.implicitHeight + Style.space(12)
          radius: Style.cornerRadius
          color: Util.alpha(root.accent, 0.16)
          border.width: 1
          border.color: root.accent
          Text {
            textFormat: Text.PlainText
            id: schedBannerLab
            anchors.fill: parent
            anchors.margins: Style.space(8)
            wrapMode: Text.WordWrap
            text: root.scheduleModeLabel() + " is running. Applying a theme by hand turns the schedule off."
            color: root.fg
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }

        Row {
          spacing: Style.space(6)
          Repeater {
            model: [
              { id: "all", label: "All" },
              { id: "favorites", label: "Favorites" },
              { id: "user", label: "User" },
              { id: "stock", label: "Stock" },
              { id: "light", label: "Light" },
              { id: "dark", label: "Dark" },
              { id: "hidden", label: "Hidden" }
            ]
            delegate: Rectangle {
              required property var modelData
              width: chipText.implicitWidth + Style.space(16)
              height: Style.space(26)
              radius: Style.cornerRadius
              color: (svc && svc.filter === modelData.id) ? Util.alpha(root.accent, 0.22) : Util.alpha(root.fg, 0.06)
              border.width: 1
              border.color: (svc && svc.filter === modelData.id) ? root.accent : Util.alpha(root.fg, 0.12)

              Text {
                textFormat: Text.PlainText
                id: chipText
                anchors.centerIn: parent
                text: modelData.label
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }
              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (svc) svc.filter = modelData.id
              }
            }
          }
        }

        RowLayout {
          Layout.fillWidth: true
          Layout.fillHeight: true
          spacing: Style.space(12)

          ColumnLayout {
            Layout.preferredWidth: 380
            Layout.maximumWidth: 380
            Layout.fillWidth: false
            Layout.fillHeight: true
            spacing: Style.space(6)

            RowLayout {
              Layout.fillWidth: true
              spacing: Style.space(6)
              Rectangle {
                Layout.preferredHeight: Style.space(26)
                Layout.preferredWidth: collapseAllLabel.implicitWidth + Style.space(12)
                radius: Style.cornerRadius
                color: Util.alpha(root.fg, 0.06)
                Text {
                  textFormat: Text.PlainText
                  id: collapseAllLabel
                  anchors.centerIn: parent
                  text: "Collapse all"
                  color: root.fg
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                }
                MouseArea { anchors.fill: parent; onClicked: if (svc) svc.setCollapsedAll(true) }
              }
              Rectangle {
                Layout.preferredHeight: Style.space(26)
                Layout.preferredWidth: expandAllLabel.implicitWidth + Style.space(12)
                radius: Style.cornerRadius
                color: Util.alpha(root.fg, 0.06)
                Text {
                  textFormat: Text.PlainText
                  id: expandAllLabel
                  anchors.centerIn: parent
                  text: "Expand all"
                  color: root.fg
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                }
                MouseArea { anchors.fill: parent; onClicked: if (svc) svc.setCollapsedAll(false) }
              }
              Rectangle {
                Layout.preferredHeight: Style.space(26)
                Layout.preferredWidth: newFolderLabel.implicitWidth + Style.space(12)
                radius: Style.cornerRadius
                color: Util.alpha(root.fg, 0.06)
                Text {
                  textFormat: Text.PlainText
                  id: newFolderLabel
                  anchors.centerIn: parent
                  text: "New folder"
                  color: root.fg
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                }
                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: {
                    root.promptKind = "folder"
                    root.promptText = ""
                  }
                }
              }
              Item { Layout.fillWidth: true }
              Rectangle {
                Layout.preferredHeight: Style.space(26)
                Layout.preferredWidth: themeMenuInner.width + Style.space(14)
                radius: Style.cornerRadius
                color: (root.config.picker && root.config.picker.replaceDefault) ? Util.alpha(root.accent, 0.32) : Util.alpha(root.fg, 0.1)
                border.width: 1
                border.color: (root.config.picker && root.config.picker.replaceDefault) ? root.accent : Util.alpha(root.fg, 0.28)
                Row {
                  id: themeMenuInner
                  anchors.centerIn: parent
                  spacing: Style.space(4)
                  Rectangle {
                    width: Style.space(12)
                    height: Style.space(12)
                    radius: Style.cornerRadius
                    color: (root.config.picker && root.config.picker.replaceDefault) ? root.accent : root.bg
                    border.width: 1
                    border.color: root.fg
                    Text {
                      textFormat: Text.PlainText
                      anchors.centerIn: parent
                      visible: !!(root.config.picker && root.config.picker.replaceDefault)
                      text: "✓"
                      color: root.bg
                      font.pixelSize: 9
                      font.bold: true
                    }
                  }
                  Text {
                    textFormat: Text.PlainText
                    text: "Theme menu"
                    color: root.fg
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.caption
                    font.bold: true
                  }
                }
                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: if (svc) svc.setPickerAsked(!(root.config.picker && root.config.picker.replaceDefault))
                }
              }
            }

            Rectangle {
              id: stickyBar
              Layout.fillWidth: true
              Layout.preferredHeight: Style.space(36)
              Layout.minimumHeight: Style.space(36)
              radius: Style.cornerRadius
              color: Util.alpha(root.fg, 0.08)
              border.width: 1
              border.color: Util.alpha(root.fg, 0.16)
              Text {
                textFormat: Text.PlainText
                anchors.fill: parent
                anchors.leftMargin: Style.space(8)
                anchors.rightMargin: Style.space(8)
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
                text: {
                  var id = root.stickyFolderId
                  for (var i = 0; i < root.rows.length; i++) {
                    var row = root.rows[i]
                    if (row.rowType === "header" && row.id === id)
                      return (row.collapsed ? "▸ " : "▾ ") + (row.title || "") + " (" + String(row.themeCount != null ? row.themeCount : 0) + ")"
                  }
                  return ""
                }
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
                font.bold: true
                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: if (svc && root.stickyFolderId) svc.toggleCollapsed(root.stickyFolderId)
                }
              }
            }

          ListView {
            id: themeList
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: Style.space(4)
            cacheBuffer: 400
            boundsBehavior: Flickable.StopAtBounds
            property real wantedY: 0
            model: root.rows
            onContentYChanged: {
              if (moving || dragging || scrollBarV.pressed) wantedY = contentY
              root.updateStickyHeader()
            }
            onMovementEnded: wantedY = contentY
            onHeightChanged: root.updateStickyHeader()
            Component.onCompleted: root.updateStickyHeader()
            ScrollBar.vertical: ScrollBar {
              id: scrollBarV
              policy: ScrollBar.AsNeeded
            }
            WheelHandler {
              acceptedDevices: PointerDevice.Mouse | PointerDevice.TouchPad
              onWheel: function(event) {
                var dy = event.pixelDelta.y !== 0 ? event.pixelDelta.y : event.angleDelta.y / 4
                var maxY = Math.max(0, themeList.contentHeight - themeList.height)
                var nextY = Math.max(0, Math.min(maxY, themeList.contentY - dy * 2))
                themeList.contentY = nextY
                themeList.wantedY = nextY
                root.updateStickyHeader()
                event.accepted = true
              }
            }

            Rectangle {
              parent: themeList.contentItem
              visible: root.draggingFolderId.length > 0 && root.dropLineY >= 0
              x: 0
              y: root.dropLineY - 1
              width: themeList.width
              height: 2
              color: root.accent
              z: 100
            }

            delegate: Item {
              id: folderDelegate
              required property var modelData
              readonly property string folderId: String(modelData.id || "")
              readonly property string folderTitle: String(modelData.title || modelData.id || "")
              width: themeList.width
              height: modelData.rowType === "header" ? Style.space(36) : Style.space(64)

              Item {
                id: headerRow
                visible: modelData.rowType === "header"
                anchors.fill: parent
                z: root.draggingFolderId === modelData.id ? 20 : 0

                Rectangle {
                  anchors.fill: parent
                  radius: Style.cornerRadius
                  color: root.draggingFolderId === modelData.id ? Util.alpha(root.fg, 0.06) : "transparent"
                }

                RowLayout {
                  anchors.fill: parent
                  spacing: Style.space(4)
                  Rectangle {
                    visible: modelData.draggable === true
                    Layout.preferredWidth: Style.space(28)
                    Layout.minimumWidth: Style.space(28)
                    Layout.preferredHeight: Style.space(28)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Style.cornerRadius
                    color: Util.alpha(root.fg, 0.08)
                    Text {
                      textFormat: Text.PlainText
                      anchors.centerIn: parent
                      text: "≡"
                      color: root.muted
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.bodySmall
                    }
                    MouseArea {
                      anchors.fill: parent
                      preventStealing: true
                      hoverEnabled: true
                      cursorShape: Qt.SizeVerCursor
                      onPressed: {
                        root.draggingFolderId = modelData.id
                        root.clearDropPreview()
                      }
                      onPositionChanged: function(mouse) {
                        if (!pressed) return
                        root.updateDropTarget(this, mouse.y)
                      }
                      onReleased: function(mouse) {
                        root.dropFolder(modelData.id, this, mouse.y)
                      }
                      onCanceled: {
                        root.draggingFolderId = ""
                        root.clearDropPreview()
                      }
                    }
                  }
                  Text {
                    textFormat: Text.PlainText
                    Layout.fillWidth: true
                    elide: Text.ElideRight
                    text: (modelData.collapsed ? "▸ " : "▾ ") + (modelData.title || "") + " (" + String(modelData.themeCount != null ? modelData.themeCount : 0) + ")"
                    color: root.fg
                    font.family: root.fontFamily
                    font.pixelSize: Style.font.bodySmall
                    font.bold: true
                    MouseArea {
                      anchors.fill: parent
                      cursorShape: Qt.PointingHandCursor
                      onClicked: if (svc) svc.toggleCollapsed(modelData.id)
                    }
                  }
                  Rectangle {
                    visible: !Model.isReservedSection(modelData.id)
                    Layout.preferredHeight: Style.space(22)
                    Layout.preferredWidth: addThemesLab.implicitWidth + Style.space(14)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Style.cornerRadius
                    color: Util.alpha(root.fg, 0.08)
                    border.width: 1
                    border.color: Util.alpha(root.fg, 0.14)
                    Text {
                      textFormat: Text.PlainText
                      id: addThemesLab
                      anchors.centerIn: parent
                      text: "Add themes"
                      color: root.fg
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.caption
                      font.bold: true
                    }
                    MouseArea {
                      anchors.fill: parent
                      cursorShape: Qt.PointingHandCursor
                      onClicked: root.openAddModal(modelData.id)
                    }
                  }
                  Rectangle {
                    id: folderActBtn
                    visible: !Model.isReservedSection(modelData.id)
                    property bool menuAbove: false
                    Layout.preferredWidth: Style.space(26)
                    Layout.preferredHeight: Style.space(22)
                    Layout.alignment: Qt.AlignVCenter
                    radius: Style.cornerRadius
                    color: root.folderActionId === modelData.id ? Util.alpha(root.accent, 0.22) : Util.alpha(root.fg, 0.08)
                    border.width: 1
                    border.color: root.folderActionId === modelData.id ? root.accent : Util.alpha(root.fg, 0.14)
                    Text {
                      textFormat: Text.PlainText
                      anchors.centerIn: parent
                      text: "⋯"
                      color: root.fg
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.bodySmall
                      font.bold: true
                    }
                    MouseArea {
                      anchors.fill: parent
                      cursorShape: Qt.PointingHandCursor
                      onClicked: {
                        if (root.folderActionId === modelData.id) {
                          root.folderActionId = ""
                          folderActPopup.close()
                        } else {
                          root.folderActionId = modelData.id
                          folderActBtn.menuAbove = root.folderActMenuOpensUp(folderActBtn, folderActPopup.implicitHeight)
                          folderActPopup.open()
                        }
                      }
                    }
                    Popup {
                      id: folderActPopup
                      x: parent.width - width
                      y: folderActBtn.menuAbove ? -(height + Style.space(4)) : parent.height + Style.space(4)
                      padding: Style.space(6)
                      onAboutToShow: folderActBtn.menuAbove = root.folderActMenuOpensUp(folderActBtn, implicitHeight || height)
                      modal: false
                      dim: false
                      closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside
                      onClosed: if (root.folderActionId === folderDelegate.folderId) root.folderActionId = ""
                      background: Rectangle {
                        color: root.bg
                        radius: Style.cornerRadius
                        border.width: 1
                        border.color: Util.alpha(root.fg, 0.18)
                      }
                      contentItem: Column {
                        spacing: Style.space(2)
                        Repeater {
                          model: [
                            { id: "rename", label: "Rename" },
                            { id: "delete", label: "Delete" }
                          ]
                          delegate: Rectangle {
                            required property var modelData
                            readonly property string actId: modelData.id
                            readonly property string actLabel: modelData.label
                            width: Math.max(Style.space(96), actLab.implicitWidth + Style.space(20))
                            height: Style.space(28)
                            radius: Style.cornerRadius
                            color: actHover.containsMouse ? Util.alpha(root.accent, 0.16) : "transparent"
                            Text {
                              textFormat: Text.PlainText
                              id: actLab
                              anchors.verticalCenter: parent.verticalCenter
                              anchors.left: parent.left
                              anchors.leftMargin: Style.space(8)
                              text: actLabel
                              color: root.fg
                              font.family: root.fontFamily
                              font.pixelSize: Style.font.caption
                            }
                            MouseArea {
                              id: actHover
                              anchors.fill: parent
                              hoverEnabled: true
                              cursorShape: Qt.PointingHandCursor
                              onClicked: {
                                folderActPopup.close()
                                root.folderActionId = ""
                                if (actId === "rename") {
                                  root.promptKind = "rename"
                                  root.promptFolderId = folderDelegate.folderId
                                  root.promptText = folderDelegate.folderTitle
                                } else if (actId === "delete") {
                                  root.confirmFolderId = folderDelegate.folderId
                                  root.confirmFolderName = folderDelegate.folderTitle
                                }
                              }
                            }
                          }
                        }
                      }
                    }
                    Connections {
                      target: root
                      function onFolderActionIdChanged() {
                        if (root.folderActionId !== folderDelegate.folderId && folderActPopup.opened)
                          folderActPopup.close()
                      }
                    }
                  }
                  Rectangle {
                    visible: modelData.id === "favorites" || modelData.id === "recents" || modelData.id === "added" || modelData.id === "user" || modelData.id === "stock" || !Model.isReservedSection(modelData.id)
                    Layout.preferredHeight: Style.space(22)
                    Layout.preferredWidth: Style.space(78)
                    radius: Style.cornerRadius
                    color: root.folderShowsInPicker(modelData.id) ? Util.alpha(root.accent, 0.32) : Util.alpha(root.fg, 0.1)
                    border.width: 1
                    border.color: root.folderShowsInPicker(modelData.id) ? root.accent : Util.alpha(root.fg, 0.28)
                    Row {
                      anchors.centerIn: parent
                      spacing: Style.space(4)
                      Rectangle {
                        width: Style.space(12)
                        height: Style.space(12)
                        radius: Style.cornerRadius
                        color: root.folderShowsInPicker(modelData.id) ? root.accent : root.bg
                        border.width: 1
                        border.color: root.fg
                        Text {
                          textFormat: Text.PlainText
                          anchors.centerIn: parent
                          visible: root.folderShowsInPicker(modelData.id)
                          text: "✓"
                          color: root.bg
                          font.pixelSize: 9
                          font.bold: true
                        }
                      }
                      Text {
                        textFormat: Text.PlainText
                        text: "Picker"
                        color: root.fg
                        font.family: root.fontFamily
                        font.pixelSize: Style.font.caption
                        font.bold: true
                      }
                    }
                    MouseArea {
                      anchors.fill: parent
                      cursorShape: Qt.PointingHandCursor
                      onClicked: if (svc) svc.setFolderInPicker(modelData.id, !root.folderShowsInPicker(modelData.id))
                    }
                  }
                }
              }

              Rectangle {
                visible: modelData.rowType === "theme"
                anchors.fill: parent
                radius: Style.cornerRadius
                color: modelData.slug === root.selectedSlug ? Util.alpha(root.accent, 0.16) : "transparent"
                border.width: modelData.current === true ? 1 : 0
                border.color: root.accent

                Row {
                  anchors.fill: parent
                  anchors.margins: Style.space(6)
                  spacing: Style.space(8)

                  Rectangle {
                    width: Style.space(72)
                    height: parent.height
                    radius: Style.cornerRadius
                    clip: true
                    color: Util.alpha(root.fg, 0.06)
                    Image {
                      id: thumb
                      anchors.fill: parent
                      source: modelData.preview ? Util.fileUrl(modelData.preview) : ""
                      fillMode: Image.PreserveAspectCrop
                      asynchronous: true
                      cache: true
                      sourceSize.width: 160
                      sourceSize.height: 100
                    }
                    Text {
                      textFormat: Text.PlainText
                      visible: !modelData.preview || thumb.status === Image.Error
                      anchors.centerIn: parent
                      text: "—"
                      color: root.muted
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.caption
                    }
                  }

                  Column {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - (Model.isReservedSection(modelData.section) ? Style.space(118) : Style.space(148))
                    spacing: 2
                    Text {
                      textFormat: Text.PlainText
                      width: parent.width
                      text: (modelData.name || modelData.slug || "")
                      elide: Text.ElideRight
                      color: modelData.current === true ? root.accent : root.fg
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.body
                      font.bold: modelData.current === true
                    }
                    Text {
                      textFormat: Text.PlainText
                      text: (modelData.source === "user" ? "User" : "Stock") + (modelData.mode ? " · " + modelData.mode : "")
                      color: root.muted
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.caption
                    }
                  }
                }

                MouseArea {
                  anchors.fill: parent
                  cursorShape: Qt.PointingHandCursor
                  onClicked: root.selectedSlug = modelData.slug
                  onDoubleClicked: if (svc) svc.requestManualApply(modelData.slug)
                }

                Row {
                  id: themeRowActs
                  anchors.right: parent.right
                  anchors.verticalCenter: parent.verticalCenter
                  anchors.rightMargin: Style.space(6)
                  spacing: Style.space(2)
                  z: 3
                  Rectangle {
                    id: removeFromFolderHit
                    visible: !Model.isReservedSection(modelData.section)
                    width: Style.space(28)
                    height: Style.space(28)
                    radius: Style.cornerRadius
                    color: removeFromFolderMouse.containsMouse ? Util.alpha(root.accent, 0.28) : "transparent"
                    Accessible.name: "Remove from folder"
                    Text {
                      textFormat: Text.PlainText
                      anchors.centerIn: parent
                      text: "✕"
                      color: root.muted
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.bodySmall
                    }
                    MouseArea {
                      id: removeFromFolderMouse
                      anchors.fill: parent
                      hoverEnabled: true
                      cursorShape: Qt.PointingHandCursor
                      onClicked: if (svc) svc.removeFromFolder(modelData.slug, modelData.section)
                    }
                  }
                  Rectangle {
                    id: starHit
                    width: Style.space(28)
                    height: Style.space(28)
                    radius: Style.cornerRadius
                    color: starMouse.containsMouse ? Util.alpha(root.accent, 0.28) : "transparent"
                    Text {
                      textFormat: Text.PlainText
                      anchors.centerIn: parent
                      text: root.config.favorites.indexOf(modelData.slug) >= 0 ? "★" : "☆"
                      color: root.config.favorites.indexOf(modelData.slug) >= 0 ? root.accent : root.muted
                      font.family: root.fontFamily
                      font.pixelSize: Style.font.body
                    }
                    MouseArea {
                      id: starMouse
                      anchors.fill: parent
                      hoverEnabled: true
                      cursorShape: Qt.PointingHandCursor
                      onClicked: if (svc) svc.toggleFavorite(modelData.slug)
                    }
                  }
                }
              }
            }
          }
          }

          PreviewPane { panel: root }
        }
          }

          ScheduleView { panel: root }
        }

        Text {
          textFormat: Text.PlainText
          Layout.fillWidth: true
          text: root.mainView === "schedule"
            ? i18nStrings.t("footer.schedule")
            : i18nStrings.t("footer.catalog")
          color: root.muted
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
          wrapMode: Text.WordWrap
        }
      }

      CatalogModals { panel: root }
    }
  }

  Component.onDestruction: {
    if (root.svc) root.svc.panelOpen = false
  }
}
