.pragma library

function defaultConfig() {
  return {
    favorites: [],
    hidden: [],
    recents: [],
    folders: [],
    collapsed: { recents: true, added: true },
    clock12: false,
    picker: {
      asked: false,
      replaceDefault: false,
      defaultFolder: "all",
      includeFavorites: true,
      includeUser: true,
      includeStock: true,
      includeRecents: false,
      includeAdded: false,
      lastFolder: "",
      lastSlug: "",
      lastFocusRow: "themes"
    },
    sectionOrder: ["favorites", "recents", "added", "user", "stock"],
    schedule: {
      enabled: false,
      rules: [],
      sun: { enabled: false, day: "", night: "" },
      mode: "off"
    },
    wallpaperCycle: {
      enabled: false,
      folderId: "",
      minutes: 5,
      seconds: 0,
      lastPath: "",
      lastAt: 0
    },
    defaultWallpapers: {},
    themeCycle: {
      folderId: "",
      minutes: 30,
      seconds: 0,
      lastSlug: "",
      lastAt: 0,
      wallpaperEnabled: false,
      wallpaperMinutes: 5,
      wallpaperSeconds: 0,
      lastPath: "",
      wallpaperLastAt: 0
    }
  }
}

var RESERVED_SECTIONS = {
  recents: true,
  added: true,
  favorites: true,
  user: true,
  stock: true,
  hidden: true,
  all: true
}

function isValidSlug(slug) {
  var s = String(slug || "")
  return /^[A-Za-z0-9][A-Za-z0-9._-]*$/.test(s) && s.indexOf("..") < 0
}

var MAX_THEMES = 256
var MAX_BACKGROUNDS = 48
var MAX_FOLDERS = 64
var MAX_RULES = 48
var MAX_FAVORITES = 256
var MAX_RECENTLY_ADDED = 20
var MAX_PATH = 512
var MAX_NAME = 80
var MAX_CATALOG_CHARS = 1048576
var MAX_CONFIG_CHARS = 262144

function capString(s, max) {
  s = String(s == null ? "" : s)
  if (s.length > max) return s.slice(0, max)
  return s
}

function parseGitUpdateLine(line) {
  var raw = String(line || "")
  if (!raw || raw.length > 1024) return null
  var o
  try { o = JSON.parse(raw) } catch (e) { return null }
  if (!o || typeof o !== "object") return null
  var ev = String(o.event || "")
  if (ev === "start") {
    var total = Number(o.total) || 0
    if (total < 0) total = 0
    if (total > MAX_THEMES) total = MAX_THEMES
    return { event: "start", total: total }
  }
  if (ev === "done") return { event: "done" }
  if (ev === "theme") {
    var slug = String(o.slug || "")
    if (!isValidSlug(slug)) return null
    var status = String(o.status || "")
    if (status !== "checking" && status !== "available" && status !== "current" && status !== "failed")
      return null
    return {
      event: "theme",
      slug: slug,
      name: capString(o.name || slug, MAX_NAME),
      status: status,
      detail: capString(o.detail || "", 240)
    }
  }
  return null
}

function gitUpdateSummary(rows) {
  var list = rows || []
  var available = 0
  var current = 0
  var failed = 0
  for (var i = 0; i < list.length; i++) {
    if (list[i].status === "available") available++
    else if (list[i].status === "current") current++
    else if (list[i].status === "failed") failed++
  }
  if (!list.length) return "No git-installed user themes to check."
  var parts = []
  if (available) parts.push(available + (available === 1 ? " update available" : " updates available"))
  if (current) parts.push(current + " already current")
  if (failed) parts.push(failed + (failed === 1 ? " failed" : " failed"))
  if (!parts.length) return "Checking git themes…"
  return parts.join(" · ")
}

function hasGitThemes(themes) {
  var list = themes || []
  for (var i = 0; i < list.length; i++) if (list[i] && list[i].git) return true
  return false
}

function capPath(s) {
  s = String(s == null ? "" : s)
  if (!s || s.indexOf("..") >= 0 || s.length > MAX_PATH) return ""
  return s
}

function isLivePath(path) {
  return /\.(mp4|m4v|mov|webm|mkv|avi)$/i.test(String(path || ""))
}

function isAnimatedImagePath(path) {
  return /\.gif$/i.test(String(path || ""))
}

function liveVideoPath(theme, path) {
  if (!path) return ""
  var p = String(path)
  if (isLivePath(p)) return p
  if (theme && theme.backgroundLoops && theme.backgroundLoops[p]) return theme.backgroundLoops[p]
  return ""
}

function introVideoPath(theme, path) {
  if (!path) return ""
  var p = String(path)
  if (theme && theme.backgroundIntros && theme.backgroundIntros[p]) return theme.backgroundIntros[p]
  return ""
}

function isAnimatedBackground(theme, path) {
  return !!liveVideoPath(theme, path) || isAnimatedImagePath(path)
}

function maxCatalogChars() { return MAX_CATALOG_CHARS }
function maxConfigChars() { return MAX_CONFIG_CHARS }
function maxThemes() { return MAX_THEMES }

function boundCatalog(themes) {
  if (!Array.isArray(themes)) return []
  var out = []
  for (var i = 0; i < themes.length && out.length < MAX_THEMES; i++) {
    var src = themes[i]
    if (!src || !isValidSlug(src.slug)) continue
    var t = {}
    for (var k in src) t[k] = src[k]
    t.slug = String(src.slug)
    t.name = capString(src.name || src.slug, MAX_NAME)
    t.path = capPath(src.path)
    t.preview = capPath(src.preview)
    t.appPreview = capPath(src.appPreview)
    t.thumbnail = capPath(src.thumbnail)
    t.currentBackground = capPath(src.currentBackground)
    var bgs = []
    var raw = src.backgrounds
    if (Array.isArray(raw)) {
      for (var j = 0; j < raw.length && bgs.length < MAX_BACKGROUNDS; j++) {
        var p = capPath(raw[j])
        if (p) bgs.push(p)
      }
    }
    t.backgrounds = bgs
    var owned = []
    var rawOwned = src.ownedBackgrounds
    if (Array.isArray(rawOwned)) {
      for (var n = 0; n < rawOwned.length && owned.length < MAX_BACKGROUNDS; n++) {
        var op = capPath(rawOwned[n])
        if (!op) continue
        var keep = false
        for (var b = 0; b < bgs.length; b++) if (bgs[b] === op) keep = true
        if (keep) owned.push(op)
      }
    }
    t.ownedBackgrounds = owned
    var posters = {}
    var rawPosters = src.backgroundPosters
    if (rawPosters && typeof rawPosters === "object" && !Array.isArray(rawPosters)) {
      var posterKeys = Object.keys(rawPosters)
      for (var p = 0; p < posterKeys.length; p++) {
        var videoPath = capPath(posterKeys[p])
        var posterPath = capPath(rawPosters[posterKeys[p]])
        if (!videoPath || !posterPath || !isLivePath(videoPath)) continue
        var listed = false
        for (var q = 0; q < bgs.length; q++) if (bgs[q] === videoPath) listed = true
        if (listed) posters[videoPath] = posterPath
      }
    }
    t.backgroundPosters = posters
    var loops = {}
    var rawLoops = src.backgroundLoops
    if (rawLoops && typeof rawLoops === "object" && !Array.isArray(rawLoops)) {
      var loopKeys = Object.keys(rawLoops)
      for (var lp = 0; lp < loopKeys.length; lp++) {
        var bgPath = capPath(loopKeys[lp])
        var loopPath = capPath(rawLoops[loopKeys[lp]])
        if (!bgPath || !loopPath || !isLivePath(loopPath)) continue
        var bgListed = (t.current && bgPath === t.currentBackground) || bgPath === t.preview
        if (!bgListed) {
          for (var lq = 0; lq < bgs.length; lq++) if (bgs[lq] === bgPath) bgListed = true
        }
        if (bgListed) loops[bgPath] = loopPath
      }
    }
    t.backgroundLoops = loops
    var intros = {}
    var rawIntros = src.backgroundIntros
    if (rawIntros && typeof rawIntros === "object" && !Array.isArray(rawIntros)) {
      var introKeys = Object.keys(rawIntros)
      for (var ip = 0; ip < introKeys.length; ip++) {
        var introBg = capPath(introKeys[ip])
        var introPath = capPath(rawIntros[introKeys[ip]])
        if (!introBg || !introPath || !isLivePath(introPath)) continue
        var introListed = (t.current && introBg === t.currentBackground) || introBg === t.preview
        if (!introListed) {
          for (var iq = 0; iq < bgs.length; iq++) if (bgs[iq] === introBg) introListed = true
        }
        if (introListed) intros[introBg] = introPath
      }
    }
    t.backgroundIntros = intros
    t.added = addedStamp(src)
    out.push(t)
  }
  return out
}

function isReservedSection(id) {
  return !!RESERVED_SECTIONS[String(id || "")]
}

function asStringArray(value, maxItems) {
  if (!Array.isArray(value)) return []
  var limit = maxItems > 0 ? maxItems : MAX_FAVORITES
  var out = []
  var seen = {}
  for (var i = 0; i < value.length && out.length < limit; i++) {
    var s = String(value[i] || "").trim()
    if (!isValidSlug(s) || seen[s]) continue
    seen[s] = true
    out.push(s)
  }
  return out
}

function normalizeFolders(raw) {
  if (!Array.isArray(raw)) return []
  var out = []
  var seenId = {}
  for (var i = 0; i < raw.length && out.length < MAX_FOLDERS; i++) {
    var f = raw[i] || {}
    var id = String(f.id || "").trim()
    var name = String(f.name || "").trim().slice(0, 40)
    if (!id) id = "folder-" + (i + 1)
    if (isReservedSection(id) || !/^[A-Za-z0-9][A-Za-z0-9._-]*$/.test(id) || id.indexOf("..") >= 0)
      continue
    if (!name) name = id
    if (seenId[id]) continue
    seenId[id] = true
    out.push({
      id: id,
      name: name,
      themes: asStringArray(f.themes, MAX_FAVORITES),
      inPicker: f.inPicker === true
    })
  }
  return out
}

function finiteStamp(value) {
  var n = Number(value)
  if (!isFinite(n) || n < 0) return 0
  return n
}

// Clock rows can walk Favorites, User, Stock, or a user folder.
// Recents and Recently added change membership on their own.
function scheduleFolderId(value) {
  var id = normalizeCycleFolderId(value)
  if (id === "recents" || id === "added") return ""
  return id
}

function normalizeRule(raw, index) {
  var r = raw && typeof raw === "object" ? raw : {}
  var id = String(r.id || "").trim()
  if (!id || !/^[A-Za-z0-9][A-Za-z0-9._-]*$/.test(id) || id.indexOf("..") >= 0)
    id = "rule-" + (index + 1)
  var folderId = scheduleFolderId(r.folderId)
  var theme = scheduleThemeKey(r.theme)
  if (folderId) theme = ""
  return {
    id: id,
    time: normalizeHHMM(r.time || r.at, "07:00"),
    theme: theme,
    folderId: folderId,
    cycleMinutes: clampMinutes(r.cycleMinutes, 30),
    lastSlug: scheduleThemeKey(r.lastSlug),
    cycleLastAt: finiteStamp(r.cycleLastAt),
    enabled: r.enabled !== false,
    wallpaperEnabled: r.wallpaperEnabled === true,
    wallpaperMinutes: clampMinutes(r.wallpaperMinutes, 5),
    wallpaperLastAt: finiteStamp(r.wallpaperLastAt)
  }
}

function newRuleId(rules) {
  var n = 1
  var ids = {}
  var list = Array.isArray(rules) ? rules : []
  for (var i = 0; i < list.length; i++) ids[list[i].id] = true
  while (ids["rule-" + n]) n++
  return "rule-" + n
}

function normalizeSchedule(raw) {
  var s = raw && typeof raw === "object" ? raw : {}
  var rules = []
  var seen = {}
  if (Array.isArray(s.rules) && s.rules.length) {
    for (var i = 0; i < s.rules.length && rules.length < 24; i++) {
      var rule = normalizeRule(s.rules[i], i)
      if (seen[rule.id]) rule.id = newRuleId(rules)
      seen[rule.id] = true
      rules.push(rule)
    }
  } else if (s.dayAt || s.nightAt || s.day || s.night) {
    rules.push(normalizeRule({ id: "rule-day", time: s.dayAt || "07:00", theme: s.day, enabled: s.mode === "clock" }, 0))
    rules.push(normalizeRule({ id: "rule-night", time: s.nightAt || "19:30", theme: s.night, enabled: s.mode === "clock" }, 1))
  }
  var sunSrc = s.sun && typeof s.sun === "object" ? s.sun : {}
  var dayFolderId = scheduleFolderId(sunSrc.dayFolderId)
  var nightFolderId = scheduleFolderId(sunSrc.nightFolderId)
  var sunDay = scheduleThemeKey(sunSrc.day || s.day)
  var sunNight = scheduleThemeKey(sunSrc.night || s.night)
  if (dayFolderId) sunDay = ""
  if (nightFolderId) sunNight = ""
  var rawMode = String(s.mode || "")
  if (rawMode === "cycle" || rawMode === "wallpaper") rawMode = "wallpapers"
  if (rawMode === "theme") rawMode = "themes"
  var cycling = rawMode === "themes" || rawMode === "wallpapers"
  var sunEnabled = !cycling && (sunSrc.enabled === true || rawMode === "sun")
  var enabled = false
  if (cycling || rawMode === "off") enabled = false
  else if (rawMode === "clock" || rawMode === "rules") enabled = true
  else if (s.enabled === true) enabled = true
  if (sunEnabled) enabled = false
  var mode = "off"
  if (rawMode === "themes" || rawMode === "wallpapers") mode = rawMode
  else if (sunEnabled) mode = "sun"
  else if (enabled) mode = "rules"
  return {
    enabled: enabled,
    rules: rules,
    sun: {
      enabled: sunEnabled,
      day: sunDay,
      night: sunNight,
      dayFolderId: dayFolderId,
      nightFolderId: nightFolderId,
      dayCycleMinutes: clampMinutes(sunSrc.dayCycleMinutes, 30),
      nightCycleMinutes: clampMinutes(sunSrc.nightCycleMinutes, 30),
      dayLastSlug: scheduleFolderId(sunSrc.dayFolderId) ? scheduleThemeKey(sunSrc.dayLastSlug) : "",
      nightLastSlug: scheduleFolderId(sunSrc.nightFolderId) ? scheduleThemeKey(sunSrc.nightLastSlug) : "",
      dayCycleLastAt: finiteStamp(sunSrc.dayCycleLastAt),
      nightCycleLastAt: finiteStamp(sunSrc.nightCycleLastAt),
      dayWallpaperEnabled: sunSrc.dayWallpaperEnabled === true,
      nightWallpaperEnabled: sunSrc.nightWallpaperEnabled === true,
      dayWallpaperMinutes: clampMinutes(sunSrc.dayWallpaperMinutes, 5),
      nightWallpaperMinutes: clampMinutes(sunSrc.nightWallpaperMinutes, 5),
      dayWallpaperLastAt: Number(sunSrc.dayWallpaperLastAt) > 0 ? Number(sunSrc.dayWallpaperLastAt) : 0,
      nightWallpaperLastAt: Number(sunSrc.nightWallpaperLastAt) > 0 ? Number(sunSrc.nightWallpaperLastAt) : 0
    },
    mode: mode,
    day: scheduleThemeKey(s.day),
    night: scheduleThemeKey(s.night),
    dayAt: normalizeHHMM(s.dayAt, "07:00"),
    nightAt: normalizeHHMM(s.nightAt, "19:30")
  }
}

function normalizeCollapsed(raw) {
  var out = { recents: true, added: true }
  if (!raw || typeof raw !== "object" || Array.isArray(raw)) return out
  var keys = Object.keys(raw)
  for (var i = 0; i < keys.length; i++) {
    var k = keys[i]
    if (!k || k.indexOf("..") >= 0) continue
    out[k] = raw[k] === true
  }
  if (raw.recents === false) out.recents = false
  if (raw.added === false) out.added = false
  return out
}

function isCollapsed(config, id) {
  var c = config && config.collapsed ? config.collapsed : { recents: true, added: true }
  if (id === "recents" || id === "added") return c[id] !== false
  return c[id] === true
}

// Directory birth time in unix seconds. 0 means unknown and sorts last.
function addedStamp(theme) {
  var n = Number(theme && theme.added)
  if (!isFinite(n) || n <= 0 || n > 1e12) return 0
  return Math.floor(n)
}

function recentlyAddedSlugs(themes, config) {
  var hidden = {}
  var listHidden = (config && config.hidden) || []
  for (var h = 0; h < listHidden.length; h++) hidden[listHidden[h]] = true
  var list = []
  var src = themes || []
  for (var i = 0; i < src.length; i++) {
    var t = src[i]
    if (!t || !isValidSlug(t.slug) || hidden[t.slug]) continue
    list.push(t)
  }
  list.sort(function(a, b) {
    var d = addedStamp(b) - addedStamp(a)
    if (d) return d
    var an = String(a.name || a.slug || "")
    var bn = String(b.name || b.slug || "")
    if (an < bn) return -1
    if (an > bn) return 1
    var as = String(a.slug)
    var bs = String(b.slug)
    if (as < bs) return -1
    if (as > bs) return 1
    return 0
  })
  var out = []
  for (var j = 0; j < list.length && out.length < MAX_RECENTLY_ADDED; j++) out.push(list[j].slug)
  return out
}

function normalizeHHMM(value, fallback) {
  var m = String(value || "").match(/^(\d{1,2}):(\d{2})$/)
  if (!m) return fallback
  var h = Number(m[1])
  var min = Number(m[2])
  if (h < 0 || h > 23 || min < 0 || min > 59) return fallback
  return (h < 10 ? "0" : "") + h + ":" + (min < 10 ? "0" : "") + min
}

function scheduleThemeKey(value) {
  var s = String(value || "")
  if (s === "__random_favorite__") return s
  return isValidSlug(s) ? s : ""
}

function minutesOf(hhmm) {
  var p = String(hhmm || "00:00").split(":")
  return Number(p[0]) * 60 + Number(p[1])
}

function fuzzyMatch(query, name, slug) {
  var q = String(query || "").trim().toLowerCase()
  if (!q) return true
  var compact = q.replace(/\s+/g, "")
  var hay = (String(name || "") + " " + String(slug || "")).toLowerCase()
  if (hay.indexOf(q) >= 0) return true
  var j = 0
  for (var i = 0; i < hay.length && j < compact.length; i++) {
    if (hay.charAt(i) === compact.charAt(j)) j++
  }
  return j === compact.length
}

function parseTimeInput(raw) {
  var s = String(raw || "").trim().toLowerCase().replace(/\s+/g, "")
  if (!s) return ""
  var am = false
  var pm = false
  if (s.slice(-2) === "am") { am = true; s = s.slice(0, -2) }
  else if (s.slice(-2) === "pm") { pm = true; s = s.slice(0, -2) }
  s = s.replace(".", ":")
  var h = 0
  var min = 0
  var m = s.match(/^(\d{1,2}):(\d{2})$/)
  if (m) {
    h = Number(m[1])
    min = Number(m[2])
  } else if (/^\d{3,4}$/.test(s)) {
    if (s.length === 3) { h = Number(s[0]); min = Number(s.slice(1)) }
    else { h = Number(s.slice(0, 2)); min = Number(s.slice(2)) }
  } else if (/^\d{1,2}$/.test(s)) {
    h = Number(s)
    min = 0
  } else return ""
  if (min < 0 || min > 59) return ""
  if (am || pm) {
    if (h < 1 || h > 12) return ""
    if (h === 12) h = 0
    if (pm) h += 12
  } else if (h < 0 || h > 23) return ""
  return (h < 10 ? "0" : "") + h + ":" + (min < 10 ? "0" : "") + min
}

function formatHourMinute(hhmm, clock12) {
  var t = normalizeHHMM(hhmm, "")
  if (!t) return ""
  if (!clock12) return t
  var p = t.split(":")
  var h = Number(p[0])
  var h12 = h % 12
  if (h12 === 0) h12 = 12
  return h12 + ":" + p[1]
}

function hourIsPm(hhmm) {
  var t = normalizeHHMM(hhmm, "")
  if (!t) return false
  return Number(t.split(":")[0]) >= 12
}

function applyMeridiem(hhmm, pm) {
  var t = normalizeHHMM(hhmm, "12:00")
  var p = t.split(":")
  var h = Number(p[0]) % 12
  if (pm) h += 12
  return (h < 10 ? "0" : "") + h + ":" + p[1]
}

function parseClockTime(raw, clock12, pm) {
  var s = String(raw || "").replace(/\s*(am|pm)\s*/ig, "").trim()
  if (!clock12) return parseTimeInput(s)
  return parseTimeInput(s + (pm ? "pm" : "am"))
}

function formatTimeDisplay(hhmm, clock12) {
  var t = formatHourMinute(hhmm, clock12)
  if (!t) return ""
  if (!clock12) return t
  return t + (hourIsPm(hhmm) ? " PM" : " AM")
}

function pickerSections(config, themes) {
  var cfg = normalizeConfig(config)
  var out = []
  function add(id, name, slugs) {
    var kept = []
    for (var i = 0; i < slugs.length; i++) {
      if (themeBySlug(themes, slugs[i])) kept.push(slugs[i])
    }
    out.push({ id: id, name: name, themes: kept })
  }
  var def = cfg.picker.defaultFolder
  var seen = {}
  function maybe(id, name, slugs, include) {
    if (!include) return
    if (seen[id]) return
    seen[id] = true
    add(id, name, slugs)
  }
  function slugsFor(id) {
    if (id === "favorites") return cfg.favorites.slice()
    if (id === "recents") return cfg.recents.slice()
    if (id === "added") return recentlyAddedSlugs(themes, cfg)
    if (id === "user") {
      var u = []
      for (var i = 0; i < themes.length; i++) if (themes[i].source === "user") u.push(themes[i].slug)
      return u
    }
    if (id === "stock") {
      var s = []
      for (var j = 0; j < themes.length; j++) if (themes[j].source === "stock") s.push(themes[j].slug)
      return s
    }
    for (var f = 0; f < cfg.folders.length; f++)
      if (cfg.folders[f].id === id) return cfg.folders[f].themes.slice()
    return []
  }
  function nameFor(id) {
    if (id === "favorites") return "Favorites"
    if (id === "recents") return "Recents"
    if (id === "added") return "Recently added"
    if (id === "user") return "User"
    if (id === "stock") return "Stock"
    for (var f = 0; f < cfg.folders.length; f++)
      if (cfg.folders[f].id === id) return cfg.folders[f].name
    return id
  }
  function includeFlag(id) {
    if (id === "favorites") return cfg.picker.includeFavorites
    if (id === "recents") return cfg.picker.includeRecents
    if (id === "added") return cfg.picker.includeAdded
    if (id === "user") return cfg.picker.includeUser
    if (id === "stock") return cfg.picker.includeStock
    for (var f = 0; f < cfg.folders.length; f++)
      if (cfg.folders[f].id === id) return cfg.folders[f].inPicker === true
    return false
  }
  if (def) maybe(def, nameFor(def), slugsFor(def), true)
  for (var k = 0; k < cfg.sectionOrder.length; k++) {
    var sid = cfg.sectionOrder[k]
    maybe(sid, nameFor(sid), slugsFor(sid), includeFlag(sid))
  }
  return out
}

function bumpHHMM(value, deltaMinutes) {
  var mins = (minutesOf(value) + Number(deltaMinutes) + 24 * 60) % (24 * 60)
  var h = Math.floor(mins / 60)
  var min = mins % 60
  min = Math.round(min / 15) * 15
  if (min === 60) { min = 0; h = (h + 1) % 24 }
  return (h < 10 ? "0" : "") + h + ":" + (min < 10 ? "0" : "") + min
}

function normalizeConfig(raw) {
  var c = raw && typeof raw === "object" ? raw : {}
  var cfg = defaultConfig()
  cfg.favorites = asStringArray(c.favorites)
  cfg.hidden = asStringArray(c.hidden)
  cfg.recents = asStringArray(c.recents).slice(0, 8)
  cfg.folders = normalizeFolders(c.folders)
  cfg.collapsed = normalizeCollapsed(c.collapsed)
  cfg.clock12 = c.clock12 === true
  cfg.picker = normalizePicker(c.picker)
  cfg.sectionOrder = normalizeSectionOrder(c.sectionOrder, cfg.folders)
  cfg.schedule = normalizeSchedule(c.schedule)
  cfg.wallpaperCycle = normalizeWallpaperCycle(c.wallpaperCycle)
  cfg.themeCycle = normalizeThemeCycle(c.themeCycle)
  cfg.defaultWallpapers = normalizeDefaultWallpapers(c.defaultWallpapers)
  cfg.wallpaperCycle.enabled = cfg.schedule.mode === "wallpapers"
  return cfg
}

function normalizeDefaultWallpapers(raw) {
  var src = raw && typeof raw === "object" && !Array.isArray(raw) ? raw : {}
  var out = {}
  for (var k in src) {
    if (!isValidSlug(k)) continue
    var p = String(src[k] || "")
    if (!p || p.indexOf("..") >= 0) continue
    out[k] = p
  }
  return out
}

function defaultWallpaper(config, theme) {
  if (!theme) return ""
  var slug = typeof theme === "string" ? theme : String(theme.slug || "")
  var map = (config && config.defaultWallpapers) || {}
  var path = String(map[slug] || "")
  if (!path || path.indexOf("..") >= 0) return ""
  var bgs = theme && theme.backgrounds ? theme.backgrounds : []
  if (typeof theme === "string") return path
  for (var i = 0; i < bgs.length; i++) if (bgs[i] === path) return path
  return ""
}

function applyDefaultPreviews(themes, config) {
  var list = Array.isArray(themes) ? themes : []
  var out = []
  for (var i = 0; i < list.length; i++) {
    var src = list[i]
    var t = {}
    for (var k in src) t[k] = src[k]
    var path = defaultWallpaper(config, t)
    if (path) {
      if (t.preview !== path) {
        t.preview = path
        t.thumbnail = path
      }
    }
    out.push(t)
  }
  return out
}

function normalizePicker(raw) {
  var p = raw && typeof raw === "object" ? raw : {}
  var def = String(p.defaultFolder || "all")
  if (!def) def = "all"
  return {
    asked: p.asked === true,
    replaceDefault: p.replaceDefault === true,
    defaultFolder: def,
    includeFavorites: p.includeFavorites !== false,
    includeUser: p.includeUser !== false,
    includeStock: p.includeStock !== false,
    includeRecents: p.includeRecents === true,
    includeAdded: p.includeAdded === true,
    lastFolder: String(p.lastFolder || ""),
    lastSlug: String(p.lastSlug || ""),
    lastFocusRow: p.lastFocusRow === "folders" ? "folders" : "themes"
  }
}

function defaultSectionOrder(folders) {
  var order = ["favorites", "recents", "added"]
  var list = Array.isArray(folders) ? folders : []
  for (var i = 0; i < list.length; i++) order.push(list[i].id)
  order.push("user", "stock")
  return order
}

function normalizeSectionOrder(raw, folders) {
  var allowed = { favorites: true, recents: true, added: true, user: true, stock: true }
  var list = Array.isArray(folders) ? folders : []
  for (var i = 0; i < list.length; i++) allowed[list[i].id] = true
  var out = []
  var seen = {}
  var src = Array.isArray(raw) ? raw : []
  var rawHadAdded = false
  for (var j = 0; j < src.length; j++) {
    var id = String(src[j] || "").trim()
    if (id === "added") rawHadAdded = true
    if (!allowed[id] || seen[id]) continue
    seen[id] = true
    out.push(id)
  }
  var defaults = defaultSectionOrder(list)
  for (var k = 0; k < defaults.length; k++) {
    if (seen[defaults[k]]) continue
    seen[defaults[k]] = true
    out.push(defaults[k])
  }
  // Saved orders from before this section exist. Park it under Recents once.
  if (!rawHadAdded) {
    var addedAt = out.indexOf("added")
    var recAt = out.indexOf("recents")
    if (addedAt >= 0 && recAt >= 0 && addedAt !== recAt + 1) {
      out.splice(addedAt, 1)
      recAt = out.indexOf("recents")
      out.splice(recAt + 1, 0, "added")
    }
  }
  return out
}

function clampMinutes(value, fallback) {
  var minutes = Math.round(Number(value))
  if (!isFinite(minutes) || minutes < 1) minutes = fallback
  if (minutes > 1440) minutes = 1440
  return minutes
}

function clampSeconds(value) {
  var seconds = Math.round(Number(value))
  if (!isFinite(seconds) || seconds < 10) return 0
  if (seconds > 1440 * 60) seconds = 1440 * 60
  return seconds
}

function cycleIntervalMs(minutes, seconds, fallbackMinutes) {
  var s = clampSeconds(seconds)
  if (s >= 10) return s * 1000
  return clampMinutes(minutes, fallbackMinutes) * 60000
}

function normalizeCycleFolderId(value) {
  var folderId = String(value || "").trim()
  if (folderId && (!/^[A-Za-z0-9][A-Za-z0-9._-]*$/.test(folderId) || folderId.indexOf("..") >= 0))
    return ""
  return folderId
}

function normalizeWallpaperCycle(raw) {
  var w = raw && typeof raw === "object" ? raw : {}
  var lastPath = String(w.lastPath || "")
  if (lastPath.indexOf("..") >= 0) lastPath = ""
  var lastAt = Number(w.lastAt)
  if (!isFinite(lastAt) || lastAt < 0) lastAt = 0
  return {
    enabled: w.enabled === true,
    folderId: normalizeCycleFolderId(w.folderId),
    minutes: clampMinutes(w.minutes, 5),
    seconds: clampSeconds(w.seconds),
    lastPath: lastPath,
    lastAt: lastAt
  }
}

function normalizeThemeCycle(raw) {
  var t = raw && typeof raw === "object" ? raw : {}
  var lastPath = String(t.lastPath || "")
  if (lastPath.indexOf("..") >= 0) lastPath = ""
  var lastAt = Number(t.lastAt)
  if (!isFinite(lastAt) || lastAt < 0) lastAt = 0
  var wallpaperLastAt = Number(t.wallpaperLastAt)
  if (!isFinite(wallpaperLastAt) || wallpaperLastAt < 0) wallpaperLastAt = 0
  return {
    folderId: normalizeCycleFolderId(t.folderId),
    minutes: clampMinutes(t.minutes, 30),
    seconds: clampSeconds(t.seconds),
    lastSlug: scheduleThemeKey(t.lastSlug),
    lastAt: lastAt,
    wallpaperEnabled: t.wallpaperEnabled === true,
    wallpaperMinutes: clampMinutes(t.wallpaperMinutes, 5),
    wallpaperSeconds: clampSeconds(t.wallpaperSeconds),
    lastPath: lastPath,
    wallpaperLastAt: wallpaperLastAt
  }
}

function isScheduleActive(config) {
  var mode = (normalizeConfig(config).schedule || {}).mode
  return mode === "rules" || mode === "sun" || mode === "themes" || mode === "wallpapers"
}

function clearSchedule(config) {
  var next = normalizeConfig(config)
  next.schedule.enabled = false
  next.schedule.sun.enabled = false
  next.schedule.mode = "off"
  next.schedule = normalizeSchedule(next.schedule)
  next.wallpaperCycle.enabled = false
  next.wallpaperCycle = normalizeWallpaperCycle(next.wallpaperCycle)
  return next
}

function scheduleActiveLabel(config) {
  var mode = (normalizeConfig(config).schedule || {}).mode
  if (mode === "rules") return "Timed Themes"
  if (mode === "sun") return "Sunrise / sunset"
  if (mode === "themes") return "Theme cycle"
  if (mode === "wallpapers") return "Wallpaper cycle"
  return ""
}

function isReorderableSection(id) {
  var s = String(id || "")
  return s === "favorites" || s === "recents" || s === "added" || s === "user" || s === "stock" || !isReservedSection(s)
}

function moveIdBefore(ids, fromId, toId) {
  var out = Array.isArray(ids) ? ids.slice() : []
  var from = out.indexOf(fromId)
  var to = out.indexOf(toId)
  if (from < 0 || to < 0 || from === to) return Array.isArray(ids) ? ids.slice() : []
  out.splice(from, 1)
  to = out.indexOf(toId)
  if (to < 0) return Array.isArray(ids) ? ids.slice() : []
  out.splice(to, 0, fromId)
  return out
}

function sectionDisplayName(config, id) {
  if (id === "favorites") return "Favorites"
  if (id === "recents") return "Recents"
  if (id === "added") return "Recently added"
  if (id === "user") return "User"
  if (id === "stock") return "Stock"
  var folders = (config && config.folders) || []
  for (var i = 0; i < folders.length; i++)
    if (folders[i].id === id) return folders[i].name
  return id
}

function cycleSlugs(config, themes, folderId) {
  var cfg = normalizeConfig(config)
  var raw = slugsInSection(cfg, themes, folderId)
  var out = []
  var seen = {}
  for (var i = 0; i < raw.length; i++) {
    var s = raw[i]
    if (!s || seen[s]) continue
    if (cfg.hidden.indexOf(s) >= 0) continue
    if (!themeBySlug(themes, s)) continue
    seen[s] = true
    out.push(s)
  }
  return out
}

function syncThemeCycleState(config, themes, currentSlug) {
  var cfg = normalizeConfig(config)
  var t = cfg.themeCycle
  var folderStillThere = false
  if (t.folderId === "favorites" || t.folderId === "recents" || t.folderId === "added" || t.folderId === "user" || t.folderId === "stock")
    folderStillThere = true
  else {
    for (var i = 0; i < cfg.folders.length; i++)
      if (cfg.folders[i].id === t.folderId) folderStillThere = true
  }
  if (!folderStillThere) t.folderId = ""
  var slugs = t.folderId ? cycleSlugs(cfg, themes, t.folderId) : []
  if (t.lastSlug && slugs.indexOf(t.lastSlug) < 0)
    t.lastSlug = (currentSlug && slugs.indexOf(currentSlug) >= 0) ? currentSlug : (slugs[0] || "")
  cfg.themeCycle = t
  return cfg
}

function slugsInSection(config, themes, id) {
  var cfg = normalizeConfig(config)
  if (id === "favorites") return cfg.favorites.slice()
  if (id === "recents") return cfg.recents.slice()
  if (id === "added") return recentlyAddedSlugs(themes, cfg)
  if (id === "user") {
    var u = []
    for (var i = 0; i < themes.length; i++) if (themes[i].source === "user") u.push(themes[i].slug)
    return u
  }
  if (id === "stock") {
    var s = []
    for (var j = 0; j < themes.length; j++) if (themes[j].source === "stock") s.push(themes[j].slug)
    return s
  }
  for (var f = 0; f < cfg.folders.length; f++)
    if (cfg.folders[f].id === id) return cfg.folders[f].themes.slice()
  return []
}

function wallpaperCyclePaths(config, themes, onlySlug) {
  var cfg = normalizeConfig(config)
  var slugs = slugsInSection(cfg, themes, cfg.wallpaperCycle.folderId)
  var paths = []
  var seen = {}
  for (var i = 0; i < slugs.length; i++) {
    if (onlySlug && slugs[i] !== onlySlug) continue
    var t = themeBySlug(themes, slugs[i])
    var bgs = t && t.backgrounds ? t.backgrounds : []
    for (var j = 0; j < bgs.length; j++) {
      var p = String(bgs[j] || "")
      if (!p || p.indexOf("..") >= 0 || seen[p]) continue
      seen[p] = true
      paths.push(p)
    }
  }
  return paths
}

function nextWallpaper(paths, lastPath) {
  if (!paths || !paths.length) return ""
  var i = paths.indexOf(lastPath)
  return paths[(i + 1) % paths.length]
}

function themeWallpaperPaths(themes, slug) {
  var t = themeBySlug(themes, slug)
  var bgs = t && t.backgrounds ? t.backgrounds : []
  var paths = []
  var seen = {}
  for (var i = 0; i < bgs.length; i++) {
    var p = String(bgs[i] || "")
    if (!p || p.indexOf("..") >= 0 || seen[p]) continue
    seen[p] = true
    paths.push(p)
  }
  return paths
}

function cycleFolderChoices(config) {
  var cfg = normalizeConfig(config)
  var out = []
  for (var i = 0; i < cfg.sectionOrder.length; i++) {
    var id = cfg.sectionOrder[i]
    out.push({ id: id, name: sectionDisplayName(cfg, id) })
  }
  return out
}

function scheduleFolderChoices(config) {
  var choices = cycleFolderChoices(config)
  var out = []
  for (var i = 0; i < choices.length; i++) {
    if (choices[i].id === "recents" || choices[i].id === "added") continue
    out.push(choices[i])
  }
  return out
}

function scheduleTargetRows(config, themes, query, openIds) {
  var cfg = normalizeConfig(config)
  var q = String(query || "")
  var searching = q.trim().length > 0
  var open = openIds || {}
  var out = []
  if (fuzzyMatch(q, "Random favorite", "random")) {
    out.push({ kind: "random", name: "Random favorite", slug: "__random_favorite__", id: "", expanded: false, count: 0 })
  }
  var folders = scheduleFolderChoices(cfg)
  for (var i = 0; i < folders.length; i++) {
    var folder = folders[i]
    var slugs = cycleSlugs(cfg, themes, folder.id)
    var all = []
    var seen = {}
    for (var s = 0; s < slugs.length; s++) {
      if (!slugs[s] || seen[slugs[s]]) continue
      var theme = themeBySlug(themes, slugs[s])
      if (!theme) continue
      seen[slugs[s]] = true
      all.push({ slug: theme.slug, name: String(theme.name || theme.slug) })
    }
    if (folder.id === "user" || folder.id === "stock") {
      all.sort(function(a, b) {
        var an = a.name.toLowerCase()
        var bn = b.name.toLowerCase()
        if (an < bn) return -1
        if (an > bn) return 1
        if (a.slug < b.slug) return -1
        if (a.slug > b.slug) return 1
        return 0
      })
    }
    var hits = []
    for (var h = 0; h < all.length; h++) {
      if (searching && !fuzzyMatch(q, all[h].name, all[h].slug)) continue
      hits.push(all[h])
    }
    if (searching && !fuzzyMatch(q, folder.name, folder.id) && !hits.length) continue
    var expanded = searching ? hits.length > 0 : !!open[folder.id]
    out.push({
      kind: "folder",
      name: folder.name || folder.id,
      slug: "",
      id: folder.id,
      expanded: expanded,
      count: all.length
    })
    if (!expanded) continue
    for (var n = 0; n < hits.length; n++) {
      out.push({
        kind: "theme",
        name: hits[n].name,
        slug: hits[n].slug,
        id: folder.id,
        expanded: false,
        count: 0
      })
    }
  }
  return out
}

function folderStillListed(config, folderId) {
  if (!folderId) return false
  if (folderId === "favorites" || folderId === "user" || folderId === "stock") return true
  var folders = (config && config.folders) || []
  for (var i = 0; i < folders.length; i++) if (folders[i].id === folderId) return true
  return false
}

function folderHoldSlug(config, themes, folderId, lastSlug, currentSlug) {
  var slugs = cycleSlugs(config, themes, folderId)
  if (!slugs.length) return ""
  if (lastSlug && slugs.indexOf(lastSlug) >= 0) return lastSlug
  if (currentSlug && slugs.indexOf(currentSlug) >= 0) return currentSlug
  return slugs[0]
}

function activeFolderCycle(config, solarPeriod, nowMinutes) {
  var cfg = normalizeConfig(config)
  var mode = cfg.schedule.mode
  if (mode === "rules") {
    var rule = activeRule(cfg.schedule.rules, nowMinutes)
    if (!rule || !rule.folderId) return { on: false }
    return {
      on: true,
      store: "rule",
      ruleId: rule.id,
      folderId: rule.folderId,
      minutes: rule.cycleMinutes,
      lastSlug: rule.lastSlug,
      cycleLastAt: rule.cycleLastAt,
      key: rule.id
    }
  }
  if (mode === "sun") {
    var sun = cfg.schedule.sun
    if (solarPeriod === "day" && sun.dayFolderId) {
      return {
        on: true,
        store: "sun-day",
        folderId: sun.dayFolderId,
        minutes: sun.dayCycleMinutes,
        lastSlug: sun.dayLastSlug,
        cycleLastAt: sun.dayCycleLastAt,
        key: "sun-day"
      }
    }
    if (solarPeriod === "night" && sun.nightFolderId) {
      return {
        on: true,
        store: "sun-night",
        folderId: sun.nightFolderId,
        minutes: sun.nightCycleMinutes,
        lastSlug: sun.nightLastSlug,
        cycleLastAt: sun.nightCycleLastAt,
        key: "sun-night"
      }
    }
  }
  return { on: false }
}

function stampFolderCycle(config, spec, patch) {
  var cfg = normalizeConfig(config)
  var change = patch && typeof patch === "object" ? patch : {}
  if (!spec || !spec.store) return cfg
  var stamp = finiteStamp(change.cycleLastAt)
  if (spec.store === "rule") {
    for (var i = 0; i < cfg.schedule.rules.length; i++) {
      if (cfg.schedule.rules[i].id !== spec.ruleId) continue
      if (change.lastSlug !== undefined) cfg.schedule.rules[i].lastSlug = scheduleThemeKey(change.lastSlug)
      if (change.cycleLastAt !== undefined) cfg.schedule.rules[i].cycleLastAt = stamp
      if (change.resetWallpaper) cfg.schedule.rules[i].wallpaperLastAt = stamp || Date.now()
      break
    }
  } else if (spec.store === "sun-day") {
    if (change.lastSlug !== undefined) cfg.schedule.sun.dayLastSlug = scheduleThemeKey(change.lastSlug)
    if (change.cycleLastAt !== undefined) cfg.schedule.sun.dayCycleLastAt = stamp
    if (change.resetWallpaper) cfg.schedule.sun.dayWallpaperLastAt = stamp || Date.now()
  } else if (spec.store === "sun-night") {
    if (change.lastSlug !== undefined) cfg.schedule.sun.nightLastSlug = scheduleThemeKey(change.lastSlug)
    if (change.cycleLastAt !== undefined) cfg.schedule.sun.nightCycleLastAt = stamp
    if (change.resetWallpaper) cfg.schedule.sun.nightWallpaperLastAt = stamp || Date.now()
  }
  return cfg
}

function syncScheduleFolders(config) {
  var cfg = normalizeConfig(config)
  for (var i = 0; i < cfg.schedule.rules.length; i++) {
    if (cfg.schedule.rules[i].folderId && !folderStillListed(cfg, cfg.schedule.rules[i].folderId))
      cfg.schedule.rules[i].folderId = ""
  }
  if (cfg.schedule.sun.dayFolderId && !folderStillListed(cfg, cfg.schedule.sun.dayFolderId))
    cfg.schedule.sun.dayFolderId = ""
  if (cfg.schedule.sun.nightFolderId && !folderStillListed(cfg, cfg.schedule.sun.nightFolderId))
    cfg.schedule.sun.nightFolderId = ""
  return cfg
}

function knownSlugs(themes) {
  var set = {}
  for (var i = 0; i < themes.length; i++) set[themes[i].slug] = true
  return set
}

function dropThemeFromConfig(config, slug) {
  var cfg = normalizeConfig(config)
  if (!isValidSlug(slug)) return cfg
  function without(list) {
    var out = []
    for (var i = 0; i < list.length; i++) if (list[i] !== slug) out.push(list[i])
    return out
  }
  cfg.favorites = without(cfg.favorites)
  cfg.hidden = without(cfg.hidden)
  cfg.recents = without(cfg.recents)
  for (var f = 0; f < cfg.folders.length; f++)
    cfg.folders[f].themes = without(cfg.folders[f].themes)
  if (cfg.schedule.day === slug) cfg.schedule.day = ""
  if (cfg.schedule.night === slug) cfg.schedule.night = ""
  for (var r = 0; r < cfg.schedule.rules.length; r++) {
    if (cfg.schedule.rules[r].theme === slug) cfg.schedule.rules[r].theme = ""
  }
  if (cfg.schedule.sun.day === slug) cfg.schedule.sun.day = ""
  if (cfg.schedule.sun.night === slug) cfg.schedule.sun.night = ""
  if (cfg.picker.lastSlug === slug) cfg.picker.lastSlug = ""
  var defaults = {}
  for (var k in cfg.defaultWallpapers) {
    if (k !== slug) defaults[k] = cfg.defaultWallpapers[k]
  }
  cfg.defaultWallpapers = defaults
  if (cfg.themeCycle && cfg.themeCycle.lastSlug === slug) cfg.themeCycle.lastSlug = ""
  return cfg
}

function canDeleteFromOs(theme, currentSlug) {
  if (!theme || theme.source !== "user") return false
  if (!isValidSlug(theme.slug)) return false
  if (theme.slug === currentSlug) return false
  return true
}

function canRenameTheme(theme) {
  return !!(theme && theme.source === "user" && isValidSlug(theme.slug))
}

function slugifyThemeName(name) {
  var s = String(name || "").trim().toLowerCase()
  s = s.replace(/[^a-z0-9._-]+/g, "-").replace(/-+/g, "-").replace(/^[-.]+|[-.]+$/g, "")
  return isValidSlug(s) ? s : ""
}

function themeTitle(slug) {
  var s = String(slug || "").replace(/-/g, " ")
  return s.replace(/(^| )([a-z])/g, function(_sp, lead, ch) { return lead + ch.toUpperCase() })
}

function backgroundOwned(theme, path) {
  if (!theme || !path) return false
  var owned = theme.ownedBackgrounds || []
  for (var i = 0; i < owned.length; i++) if (owned[i] === path) return true
  return false
}

function mapRewrittenPath(path, rewrites) {
  var s = String(path || "")
  var rules = Array.isArray(rewrites) ? rewrites : []
  for (var i = 0; i < rules.length; i++) {
    var from = String(rules[i] && rules[i].from || "")
    var to = String(rules[i] && rules[i].to || "")
    if (from.length < 12 || to.length < 12) continue
    if (from.indexOf("..") >= 0 || to.indexOf("..") >= 0) continue
    if (s === from || s.indexOf(from + "/") === 0) return to + s.slice(from.length)
  }
  return s
}

function rewriteConfigPaths(config, rewrites) {
  var cfg = normalizeConfig(config)
  var defaults = {}
  for (var k in cfg.defaultWallpapers) defaults[k] = mapRewrittenPath(cfg.defaultWallpapers[k], rewrites)
  cfg.defaultWallpapers = defaults
  cfg.wallpaperCycle.lastPath = mapRewrittenPath(cfg.wallpaperCycle.lastPath, rewrites)
  cfg.themeCycle.lastPath = mapRewrittenPath(cfg.themeCycle.lastPath, rewrites)
  return cfg
}

function renameSlugInConfig(config, from, to) {
  var cfg = normalizeConfig(config)
  if (!isValidSlug(from) || !isValidSlug(to) || from === to) return cfg
  function swap(list) {
    var out = []
    var seen = {}
    var raw = list || []
    for (var i = 0; i < raw.length; i++) {
      var s = raw[i] === from ? to : raw[i]
      if (!s || seen[s]) continue
      seen[s] = true
      out.push(s)
    }
    return out
  }
  function swapTheme(value) {
    return value === from ? to : value
  }
  cfg.favorites = swap(cfg.favorites)
  cfg.hidden = swap(cfg.hidden)
  cfg.recents = swap(cfg.recents)
  for (var f = 0; f < cfg.folders.length; f++) cfg.folders[f].themes = swap(cfg.folders[f].themes)
  cfg.schedule.day = swapTheme(cfg.schedule.day)
  cfg.schedule.night = swapTheme(cfg.schedule.night)
  for (var r = 0; r < cfg.schedule.rules.length; r++)
    cfg.schedule.rules[r].theme = swapTheme(cfg.schedule.rules[r].theme)
  cfg.schedule.sun.day = swapTheme(cfg.schedule.sun.day)
  cfg.schedule.sun.night = swapTheme(cfg.schedule.sun.night)
  if (cfg.picker.lastSlug === from) cfg.picker.lastSlug = to
  if (cfg.themeCycle.lastSlug === from) cfg.themeCycle.lastSlug = to
  var defaults = {}
  for (var k in cfg.defaultWallpapers) {
    var key = k === from ? to : k
    if (!defaults[key]) defaults[key] = cfg.defaultWallpapers[k]
  }
  cfg.defaultWallpapers = defaults
  return cfg
}

function dropBackgroundPath(config, path) {
  var cfg = normalizeConfig(config)
  var p = String(path || "")
  if (!p) return cfg
  var defaults = {}
  for (var k in cfg.defaultWallpapers)
    if (cfg.defaultWallpapers[k] !== p) defaults[k] = cfg.defaultWallpapers[k]
  cfg.defaultWallpapers = defaults
  if (cfg.wallpaperCycle.lastPath === p) cfg.wallpaperCycle.lastPath = ""
  if (cfg.themeCycle.lastPath === p) cfg.themeCycle.lastPath = ""
  return cfg
}

function parseToolResult(raw) {
  var s = String(raw || "").trim()
  if (!s || s.length > 8192) return null
  var o
  try { o = JSON.parse(s) } catch (e) { return null }
  if (!o || typeof o !== "object") return null
  var rewrites = []
  var rawRewrites = Array.isArray(o.rewrites) ? o.rewrites : []
  for (var i = 0; i < rawRewrites.length && rewrites.length < 8; i++) {
    var from = capPath(rawRewrites[i] && rawRewrites[i].from)
    var to = capPath(rawRewrites[i] && rawRewrites[i].to)
    if (from && to && from !== to) rewrites.push({ from: from, to: to })
  }
  return {
    ok: o.ok === true,
    error: capString(o.error || "", 80),
    from: isValidSlug(o.from) ? String(o.from) : "",
    to: isValidSlug(o.to) ? String(o.to) : "",
    path: capPath(o.path),
    background: capPath(o.background),
    rewrites: rewrites
  }
}

function toolErrorText(info) {
  var err = info && info.error ? info.error : "failed"
  if (err === "exists") return "A theme with that name already exists."
  if (err === "invalid-slug") return "Use a name that becomes a theme slug."
  if (err === "same") return "Choose a different theme."
  if (err === "not-user") return "Stock themes cannot be renamed."
  if (err === "current") return "That background is on the desktop right now."
  if (err === "not-owned") return "Packaged wallpapers can be copied, not moved or deleted."
  if (err === "missing") return "That file is no longer there."
  if (err === "dest") return "That theme cannot take this background."
  return "Could not update the theme."
}

function pruneConfig(config, themes) {
  var cfg = normalizeConfig(config)
  if (!themes || !themes.length) return cfg
  var known = knownSlugs(themes)
  function keep(list) {
    var out = []
    for (var i = 0; i < list.length; i++) if (known[list[i]]) out.push(list[i])
    return out
  }
  cfg.favorites = keep(cfg.favorites)
  cfg.hidden = keep(cfg.hidden)
  cfg.recents = keep(cfg.recents)
  for (var f = 0; f < cfg.folders.length; f++)
    cfg.folders[f].themes = keep(cfg.folders[f].themes)
  if (cfg.schedule.day && !known[cfg.schedule.day] && cfg.schedule.day !== "__random_favorite__")
    cfg.schedule.day = ""
  if (cfg.schedule.night && !known[cfg.schedule.night] && cfg.schedule.night !== "__random_favorite__")
    cfg.schedule.night = ""
  for (var r = 0; r < cfg.schedule.rules.length; r++) {
    var th = cfg.schedule.rules[r].theme
    if (th && th !== "__random_favorite__" && !known[th]) cfg.schedule.rules[r].theme = ""
  }
  if (cfg.schedule.sun.day && cfg.schedule.sun.day !== "__random_favorite__" && !known[cfg.schedule.sun.day])
    cfg.schedule.sun.day = ""
  if (cfg.schedule.sun.night && cfg.schedule.sun.night !== "__random_favorite__" && !known[cfg.schedule.sun.night])
    cfg.schedule.sun.night = ""
  if (cfg.picker.lastSlug && !known[cfg.picker.lastSlug]) cfg.picker.lastSlug = ""
  var defaults = {}
  for (var slug in cfg.defaultWallpapers) {
    if (!known[slug]) continue
    var t = themeBySlug(themes, slug)
    var path = cfg.defaultWallpapers[slug]
    var bgs = t && t.backgrounds ? t.backgrounds : []
    var ok = false
    for (var b = 0; b < bgs.length; b++) if (bgs[b] === path) ok = true
    if (ok) defaults[slug] = path
  }
  cfg.defaultWallpapers = defaults
  return cfg
}

function foldersForSlug(config, slug) {
  var cfg = normalizeConfig(config)
  var out = []
  for (var i = 0; i < cfg.folders.length; i++) {
    if (cfg.folders[i].themes.indexOf(slug) >= 0) out.push(cfg.folders[i].id)
  }
  return out
}

function folderOfSlug(config, slug) {
  var ids = foldersForSlug(config, slug)
  return ids.length ? ids[0] : ""
}

function addSlugToFolder(config, folderId, slug) {
  var cfg = normalizeConfig(config)
  if (isReservedSection(folderId) || !isValidSlug(slug)) return cfg
  for (var i = 0; i < cfg.folders.length; i++) {
    if (cfg.folders[i].id === folderId) {
      if (cfg.folders[i].themes.indexOf(slug) < 0) cfg.folders[i].themes.push(slug)
      break
    }
  }
  return cfg
}

function dropSlugFromFolder(config, folderId, slug) {
  var cfg = normalizeConfig(config)
  if (isReservedSection(folderId)) return cfg
  for (var i = 0; i < cfg.folders.length; i++) {
    if (cfg.folders[i].id === folderId) {
      cfg.folders[i].themes = cfg.folders[i].themes.filter(function(s) { return s !== slug })
      break
    }
  }
  return cfg
}

function setThemeFolders(config, slug, folderIds) {
  var cfg = normalizeConfig(config)
  if (!isValidSlug(slug)) return cfg
  var want = {}
  var ids = folderIds || []
  for (var i = 0; i < ids.length; i++) {
    if (ids[i] && !isReservedSection(ids[i])) want[ids[i]] = true
  }
  for (var j = 0; j < cfg.folders.length; j++) {
    var kept = cfg.folders[j].themes.filter(function(s) { return s !== slug })
    if (want[cfg.folders[j].id]) kept.push(slug)
    cfg.folders[j].themes = kept
  }
  return cfg
}

function replaceFolderThemes(config, folderId, slugs, known) {
  var cfg = normalizeConfig(config)
  if (isReservedSection(folderId)) return cfg
  var clean = []
  var seen = {}
  var list = slugs || []
  for (var i = 0; i < list.length; i++) {
    var s = list[i]
    if (!isValidSlug(s) || seen[s]) continue
    if (known && !known[s]) continue
    seen[s] = true
    clean.push(s)
  }
  for (var j = 0; j < cfg.folders.length; j++) {
    if (cfg.folders[j].id === folderId) {
      cfg.folders[j].themes = clean
      break
    }
  }
  return cfg
}

function themeBySlug(themes, slug) {
  for (var i = 0; i < themes.length; i++) {
    if (themes[i].slug === slug) return themes[i]
  }
  return null
}

function matchesFilter(theme, config, filter, query) {
  if (!theme) return false
  var q = String(query || "").trim().toLowerCase()
  if (q && String(theme.name).toLowerCase().indexOf(q) < 0 && String(theme.slug).toLowerCase().indexOf(q) < 0)
    return false
  var hidden = config.hidden.indexOf(theme.slug) >= 0
  if (filter === "hidden") return hidden
  if (hidden) return false
  if (filter === "user") return theme.source === "user"
  if (filter === "stock") return theme.source === "stock"
  if (filter === "light") return theme.mode === "light"
  if (filter === "dark") return theme.mode === "dark"
  if (filter === "favorites") return config.favorites.indexOf(theme.slug) >= 0
  return true
}

function flatten(themes, config, filter, query) {
  var rows = []
  var shown = {}
  var cfg = normalizeConfig(config)

  function pushTheme(slug, section) {
    var t = themeBySlug(themes, slug)
    if (!t || shown[section + ":" + slug]) return
    if (!matchesFilter(t, cfg, filter, query)) return
    shown[section + ":" + slug] = true
    var row = {}
    for (var key in t) row[key] = t[key]
    row.section = section
    row.rowType = "theme"
    rows.push(row)
  }

  function pushHeader(id, title, draggable, count) {
    rows.push({
      rowType: "header",
      id: id,
      title: title,
      section: id,
      collapsed: isCollapsed(cfg, id),
      draggable: draggable === true,
      themeCount: Number(count) || 0
    })
  }

  if (filter === "hidden") {
    var hiddenHits = []
    for (var h = 0; h < themes.length; h++) {
      if (matchesFilter(themes[h], cfg, filter, query)) hiddenHits.push(themes[h].slug)
    }
    pushHeader("hidden", "Hidden", false, hiddenHits.length)
    if (!isCollapsed(cfg, "hidden")) {
      for (var hi = 0; hi < hiddenHits.length; hi++) pushTheme(hiddenHits[hi], "hidden")
    }
    return rows
  }

  function hitsFor(id) {
    var slugs = slugsInSection(cfg, themes, id)
    var hits = []
    for (var i = 0; i < slugs.length; i++) {
      var t = themeBySlug(themes, slugs[i])
      if (t && matchesFilter(t, cfg, filter, query)) hits.push(slugs[i])
    }
    return hits
  }

  for (var so = 0; so < cfg.sectionOrder.length; so++) {
    var id = cfg.sectionOrder[so]
    var hits = hitsFor(id)
    if (query && !hits.length && id !== "favorites" && id !== "recents" && id !== "added") continue
    pushHeader(id, sectionDisplayName(cfg, id), isReorderableSection(id), hits.length)
    if (!isCollapsed(cfg, id)) {
      for (var x = 0; x < hits.length; x++) pushTheme(hits[x], id)
    }
  }

  return rows
}

// Destination picker. Same section order and collapse memory as the catalog.
// A search opens matching sections for this view only and does not save that.
function destinationRows(themes, config, excludeSlug, query) {
  var cfg = normalizeConfig(config)
  var q = String(query || "").trim().toLowerCase().slice(0, 80)
  var skip = excludeSlug ? String(excludeSlug) : ""
  var rows = []
  var order = cfg.sectionOrder || []
  for (var so = 0; so < order.length; so++) {
    var id = order[so]
    if (id === "recents" || id === "added") continue
    var slugs = slugsInSection(cfg, themes, id)
    var hits = []
    var seen = {}
    for (var i = 0; i < slugs.length; i++) {
      var slug = slugs[i]
      if (!slug || slug === skip || seen[slug]) continue
      var t = themeBySlug(themes, slug)
      if (!t || !isValidSlug(t.slug)) continue
      if (cfg.hidden.indexOf(t.slug) >= 0) continue
      var label = String(t.name || t.slug)
      if (q && label.toLowerCase().indexOf(q) < 0 && String(t.slug).toLowerCase().indexOf(q) < 0) continue
      seen[slug] = true
      hits.push({ slug: t.slug, name: label })
    }
    if (id === "user" || id === "stock") {
      hits.sort(function(a, b) {
        var an = String(a.name)
        var bn = String(b.name)
        if (an < bn) return -1
        if (an > bn) return 1
        if (a.slug < b.slug) return -1
        if (a.slug > b.slug) return 1
        return 0
      })
    }
    if (!hits.length) continue
    var open = q.length > 0 || !isCollapsed(cfg, id)
    rows.push({
      rowType: "header",
      id: id,
      title: sectionDisplayName(cfg, id),
      collapsed: !open,
      themeCount: hits.length
    })
    if (!open) continue
    for (var h = 0; h < hits.length; h++) {
      rows.push({
        rowType: "theme",
        slug: hits[h].slug,
        name: hits[h].name,
        section: id
      })
    }
  }
  return rows
}

function toggleInList(list, slug) {
  var out = list.slice()
  var i = out.indexOf(slug)
  if (i >= 0) out.splice(i, 1)
  else out.unshift(slug)
  return out
}

function moveInList(list, slug, delta) {
  var out = list.slice()
  var i = out.indexOf(slug)
  if (i < 0) return out
  var j = i + delta
  if (j < 0 || j >= out.length) return out
  out.splice(i, 1)
  out.splice(j, 0, slug)
  return out
}

function pushRecent(list, slug) {
  var out = [slug]
  for (var i = 0; i < list.length; i++) {
    if (list[i] !== slug) out.push(list[i])
  }
  return out.slice(0, 8)
}

function sanitizeFolderName(name) {
  var s = String(name || "").replace(/\s+/g, " ").trim().slice(0, 40)
  return s || "Folder"
}

function newFolderId(folders) {
  var n = 1
  var ids = {}
  for (var i = 0; i < folders.length; i++) ids[folders[i].id] = true
  while (ids["folder-" + n] || isReservedSection("folder-" + n)) n++
  return "folder-" + n
}

function activeRule(rules, nowMinutes) {
  var list = []
  var raw = Array.isArray(rules) ? rules : []
  for (var i = 0; i < raw.length; i++) {
    if (raw[i].enabled === false) continue
    if (!raw[i].theme && !raw[i].folderId) continue
    list.push(raw[i])
  }
  if (!list.length) return null
  list.sort(function(a, b) { return minutesOf(a.time) - minutesOf(b.time) })
  var mins = nowMinutes
  if (mins === undefined || mins === null) {
    var now = new Date()
    mins = now.getHours() * 60 + now.getMinutes()
  }
  var chosen = list[list.length - 1]
  for (var j = 0; j < list.length; j++) {
    if (minutesOf(list[j].time) <= mins) chosen = list[j]
  }
  return chosen
}

function currentPeriod(config, solarPeriod, nowMinutes) {
  var cfg = normalizeConfig(config)
  if (cfg.schedule.sun && cfg.schedule.sun.enabled) {
    if (solarPeriod === "day" || solarPeriod === "night") return solarPeriod
    return ""
  }
  if (!cfg.schedule.enabled) return ""
  var rule = activeRule(cfg.schedule.rules, nowMinutes)
  return rule ? rule.id : ""
}

function themeSlugForBackground(themes, path) {
  if (!path) return ""
  for (var i = 0; i < themes.length; i++) {
    var bgs = themes[i].backgrounds || []
    for (var j = 0; j < bgs.length; j++) {
      if (bgs[j] === path) return themes[i].slug
    }
  }
  return ""
}

function moveFolderIds(folders, fromId, toId) {
  var ids = []
  for (var i = 0; i < folders.length; i++) ids.push(folders[i].id)
  var from = ids.indexOf(fromId)
  var to = ids.indexOf(toId)
  if (from < 0 || to < 0 || from === to) return folders
  ids.splice(from, 1)
  to = ids.indexOf(toId)
  ids.splice(to, 0, fromId)
  var map = {}
  for (var j = 0; j < folders.length; j++) map[folders[j].id] = folders[j]
  var out = []
  for (var k = 0; k < ids.length; k++) if (map[ids[k]]) out.push(map[ids[k]])
  return out
}

function headerIds(rows) {
  var ids = []
  for (var i = 0; i < rows.length; i++) {
    if (rows[i].rowType === "header") ids.push(rows[i].id)
  }
  return ids
}

function clockPeriod(nowMinutes, dayAt, nightAt) {
  var day = minutesOf(dayAt)
  var night = minutesOf(nightAt)
  if (day === night) return "day"
  if (day < night) {
    if (nowMinutes >= day && nowMinutes < night) return "day"
    return "night"
  }
  if (nowMinutes >= day || nowMinutes < night) return "day"
  return "night"
}

function pickScheduledSlug(config, themes, period, currentSlug) {
  var cfg = normalizeConfig(config)
  var key = ""
  if (cfg.schedule.sun && cfg.schedule.sun.enabled) {
    key = period === "night" ? cfg.schedule.sun.night : cfg.schedule.sun.day
  } else {
    var rule = null
    for (var r = 0; r < cfg.schedule.rules.length; r++) {
      if (cfg.schedule.rules[r].id === period) rule = cfg.schedule.rules[r]
    }
    if (!rule) rule = activeRule(cfg.schedule.rules)
    key = rule ? rule.theme : ""
  }
  if (key === "__random_favorite__") {
    var pool = []
    for (var i = 0; i < config.favorites.length; i++) {
      if (config.favorites[i] !== currentSlug) pool.push(config.favorites[i])
    }
    if (!pool.length) pool = config.favorites.slice()
    if (!pool.length) return ""
    return pool[Math.floor(Math.random() * pool.length)]
  }
  if (themeBySlug(themes, key)) return key
  return ""
}

function activeWallpaperSpec(config, solarPeriod, nowMinutes) {
  var cfg = normalizeConfig(config)
  var mode = cfg.schedule.mode
  if (mode === "wallpapers") {
    return {
      on: true,
      minutes: cfg.wallpaperCycle.minutes,
      seconds: cfg.wallpaperCycle.seconds,
      lastAt: cfg.wallpaperCycle.lastAt,
      store: "wallpaperCycle",
      key: "wallpaperCycle",
      theme: ""
    }
  }
  if (mode === "themes" && cfg.themeCycle.wallpaperEnabled) {
    return {
      on: true,
      minutes: cfg.themeCycle.wallpaperMinutes,
      seconds: cfg.themeCycle.wallpaperSeconds,
      lastAt: cfg.themeCycle.wallpaperLastAt,
      store: "themeCycle",
      key: "themeCycle",
      theme: ""
    }
  }
  if (mode === "rules") {
    var rule = activeRule(cfg.schedule.rules, nowMinutes)
    if (rule && rule.enabled && rule.wallpaperEnabled) {
      return {
        on: true,
        minutes: rule.wallpaperMinutes,
        seconds: 0,
        lastAt: rule.wallpaperLastAt,
        store: "rule",
        ruleId: rule.id,
        key: "rule:" + rule.id,
        theme: rule.folderId ? "" : rule.theme
      }
    }
  }
  if (mode === "sun") {
    if (solarPeriod === "day" && cfg.schedule.sun.dayWallpaperEnabled) {
      return {
        on: true,
        minutes: cfg.schedule.sun.dayWallpaperMinutes,
        seconds: 0,
        lastAt: cfg.schedule.sun.dayWallpaperLastAt,
        store: "sun-day",
        key: "sun-day",
        theme: cfg.schedule.sun.dayFolderId ? "" : cfg.schedule.sun.day
      }
    }
    if (solarPeriod === "night" && cfg.schedule.sun.nightWallpaperEnabled) {
      return {
        on: true,
        minutes: cfg.schedule.sun.nightWallpaperMinutes,
        seconds: 0,
        lastAt: cfg.schedule.sun.nightWallpaperLastAt,
        store: "sun-night",
        key: "sun-night",
        theme: cfg.schedule.sun.nightFolderId ? "" : cfg.schedule.sun.night
      }
    }
  }
  return { on: false, key: "", store: "", minutes: 5, seconds: 0, lastAt: 0, theme: "" }
}

function stampWallpaperLastAt(config, spec, now) {
  var cfg = normalizeConfig(config)
  if (!spec || !spec.store) return cfg
  if (spec.store === "wallpaperCycle") cfg.wallpaperCycle.lastAt = now
  else if (spec.store === "themeCycle") cfg.themeCycle.wallpaperLastAt = now
  else if (spec.store === "rule") {
    for (var i = 0; i < cfg.schedule.rules.length; i++) {
      if (cfg.schedule.rules[i].id === spec.ruleId) {
        cfg.schedule.rules[i].wallpaperLastAt = now
        break
      }
    }
  } else if (spec.store === "sun-day") cfg.schedule.sun.dayWallpaperLastAt = now
  else if (spec.store === "sun-night") cfg.schedule.sun.nightWallpaperLastAt = now
  return cfg
}

function colorKeys() {
  return ["accent", "background", "foreground", "red", "orange", "yellow", "green", "cyan", "blue", "magenta"]
}

function normalizeHex(hex) {
  var s = String(hex || "").trim()
  if (!s) return ""
  if (s.charAt(0) !== "#") s = "#" + s
  if (!/^#([0-9a-fA-F]{3}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(s)) return ""
  return s.toLowerCase()
}

function colorFor(hex) {
  return normalizeHex(hex) || "transparent"
}

function paletteLines(colors) {
  var keys = colorKeys()
  var c = colors || {}
  var out = []
  for (var i = 0; i < keys.length; i++) {
    var hex = normalizeHex(c[keys[i]])
    if (!hex) continue
    out.push(keys[i] + " = \"" + hex + "\"")
  }
  return out
}

function paletteText(colors) {
  return paletteLines(colors).join("\n")
}

function formatAddedAgo(unixSec, nowMs) {
  var stamp = Number(unixSec)
  if (!isFinite(stamp) || stamp <= 0 || stamp > 1e12) return ""
  var now = isFinite(Number(nowMs)) && Number(nowMs) > 0 ? Number(nowMs) : Date.now()
  var diff = Math.max(0, Math.floor(now / 1000) - Math.floor(stamp))
  if (diff < 60) return "just now"
  if (diff < 3600) return Math.floor(diff / 60) + "m ago"
  if (diff < 86400) return Math.floor(diff / 3600) + "h ago"
  if (diff < 30 * 86400) return Math.floor(diff / 86400) + "d ago"
  var months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
  var d = new Date(Math.floor(stamp) * 1000)
  var cur = new Date(now)
  var label = months[d.getMonth()] + " " + d.getDate()
  if (d.getFullYear() !== cur.getFullYear()) label += ", " + d.getFullYear()
  return label
}
