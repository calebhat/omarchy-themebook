#!/usr/bin/env node
const fs = require("fs")
const path = require("path")
const src = fs.readFileSync(path.join(__dirname, "..", "Model.js"), "utf8")
  .replace(/^\.pragma library\s*/, "")
eval(src + "\nmodule.exports = { defaultConfig, normalizeConfig, flatten, destinationRows, clockPeriod, bumpHHMM, pruneConfig, dropThemeFromConfig, canDeleteFromOs, canRenameTheme, slugifyThemeName, themeTitle, backgroundOwned, mapRewrittenPath, rewriteConfigPaths, renameSlugInConfig, dropBackgroundPath, parseToolResult, toolErrorText, parseGitUpdateLine, gitUpdateSummary, hasGitThemes, toggleInList, moveInList, isValidSlug, isReservedSection, currentPeriod, sanitizeFolderName, isCollapsed, activeRule, themeSlugForBackground, moveFolderIds, parseTimeInput, formatTimeDisplay, formatHourMinute, hourIsPm, applyMeridiem, parseClockTime, pickerSections, fuzzyMatch, minutesOf, moveIdBefore, wallpaperCyclePaths, nextWallpaper, cycleFolderChoices, isReorderableSection, themeWallpaperPaths, cycleIntervalMs, cycleSlugs, syncThemeCycleState, activeWallpaperSpec, isScheduleActive, clearSchedule, scheduleActiveLabel, defaultWallpaper, applyDefaultPreviews, boundCatalog, foldersForSlug, addSlugToFolder, dropSlugFromFolder, replaceFolderThemes, setThemeFolders, colorKeys, normalizeHex, colorFor, paletteLines, paletteText, formatAddedAgo, isLivePath, isAnimatedImagePath, liveVideoPath, introVideoPath, isAnimatedBackground, scheduleFolderChoices, scheduleTargetRows, folderHoldSlug, activeFolderCycle, stampFolderCycle, syncScheduleFolders }")

const m = module.exports
const cfg = m.normalizeConfig({
  favorites: ["sakura-mochi", "sakura-mochi", "", "../etc"],
  folders: [
    { id: "dark", name: "Dark", themes: ["nord", "missing"] },
    { id: "favorites", name: "Nope", themes: ["nord"] }
  ],
  schedule: { mode: "clock", day: "../x", night: "__random_favorite__" }
})
if (cfg.favorites.join() !== "sakura-mochi") throw new Error("dedupe favorites")
if (cfg.folders.length !== 1 || cfg.folders[0].id !== "dark") throw new Error("reserved folder id")
if (cfg.schedule.day !== "") throw new Error("bad schedule day")
if (cfg.schedule.night !== "__random_favorite__") throw new Error("keep random night")
if (cfg.collapsed.recents !== true) throw new Error("recents collapsed by default")
if (m.clockPeriod(8 * 60, "07:00", "19:00") !== "day") throw new Error("day period")
if (m.clockPeriod(20 * 60, "07:00", "19:00") !== "night") throw new Error("night period")
if (m.bumpHHMM("07:00", 15) !== "07:15") throw new Error("bump")
if (m.isValidSlug("../etc")) throw new Error("reject traversal slug")
if (m.isValidSlug("tokyo-night") !== true) throw new Error("accept slug")
if (!m.isReservedSection("user")) throw new Error("reserved user")
const clipped = m.sanitizeFolderName("  lots   of space  and a very long name that should clip")
if (clipped.length > 40 || clipped.indexOf("  ") >= 0 || clipped.indexOf("lots of space") !== 0)
  throw new Error("folder name " + JSON.stringify(clipped))

const themes = [
  { slug: "sakura-mochi", name: "Sakura Mochi", source: "user", mode: "dark" },
  { slug: "nord", name: "Nord", source: "stock", mode: "dark" },
  { slug: "white", name: "White", source: "stock", mode: "light" }
]
const emptyPrune = m.pruneConfig(cfg, [])
if (emptyPrune.favorites.join() !== "sakura-mochi") throw new Error("empty catalog must not wipe favorites")
const pruned = m.pruneConfig(cfg, themes)
if (pruned.folders[0].themes.join() !== "nord") throw new Error("prune missing")
const darkHeader = m.flatten(themes, pruned, "all", "").find(r => r.id === "dark")
if (!darkHeader || darkHeader.themeCount !== 1) throw new Error("folder count")
const rows = m.flatten(themes, pruned, "all", "")
if (rows[0].rowType !== "header" || rows[0].id !== "favorites") throw new Error("favorites first")
if (rows[0].themeCount !== 1) throw new Error("favorites count " + rows[0].themeCount)
const withRecents = m.normalizeConfig(Object.assign({}, pruned, { recents: ["nord"] }))
const recRows = m.flatten(themes, withRecents, "all", "")
if (recRows[0].id !== "favorites") throw new Error("favorites still first with recents")
const recHeader = recRows.find(r => r.id === "recents")
if (!recHeader || recHeader.collapsed !== true) throw new Error("recents collapsed")
if (recHeader.themeCount !== 1) throw new Error("recents count")
if (recHeader.draggable !== true) throw new Error("recents draggable")
const recIds = recRows.filter(r => r.rowType === "header").map(r => r.id)
if (recIds[0] !== "favorites" || recIds[1] !== "recents") throw new Error("recents after favorites " + recIds.join())
if (recRows.some(r => r.rowType === "theme" && r.section === "recents")) throw new Error("collapsed recents hide themes")
const emptyRec = m.flatten(themes, m.normalizeConfig({}), "all", "")
if (!emptyRec.some(r => r.id === "recents")) throw new Error("recents header when empty")
if (!emptyRec.find(r => r.id === "favorites").draggable) throw new Error("favorites draggable")
if (!emptyRec.find(r => r.id === "user").draggable) throw new Error("user draggable")
if (!emptyRec.find(r => r.id === "stock").draggable) throw new Error("stock draggable")
const reordered = m.normalizeConfig({ sectionOrder: ["stock", "user", "recents", "favorites"] })
const reorderedIds = m.flatten(themes, reordered, "all", "").filter(r => r.rowType === "header").map(r => r.id)
if (reorderedIds.join() !== "stock,user,recents,added,favorites") throw new Error("persist section order " + reorderedIds.join())
if (m.moveIdBefore(["favorites", "recents", "user"], "user", "favorites").join() !== "user,favorites,recents") throw new Error("moveIdBefore")
const cyclePaths = m.wallpaperCyclePaths(
  { wallpaperCycle: { folderId: "favorites" }, favorites: ["nord"] },
  [{ slug: "nord", backgrounds: ["/a.png", "/b.png"] }]
)
if (cyclePaths.join() !== "/a.png,/b.png") throw new Error("cycle paths")
if (m.nextWallpaper(cyclePaths, "/a.png") !== "/b.png") throw new Error("next wallpaper")
if (m.nextWallpaper(cyclePaths, "/b.png") !== "/a.png") throw new Error("cycle wrap")
if (!m.cycleFolderChoices({}).some(f => f.id === "recents" && f.name === "Recents")) throw new Error("cycle recents choice")
const oldCycle = m.normalizeConfig({ schedule: { mode: "cycle" }, wallpaperCycle: { enabled: false, folderId: "favorites", minutes: 10 } })
if (oldCycle.schedule.mode !== "wallpapers") throw new Error("migrate cycle to wallpapers " + oldCycle.schedule.mode)
if (oldCycle.wallpaperCycle.enabled !== true) throw new Error("wallpaper mode enables wallpaper")
const themeMode = m.normalizeConfig({ schedule: { mode: "themes" }, themeCycle: { folderId: "favorites", minutes: 15, wallpaperEnabled: true } })
if (themeMode.schedule.mode !== "themes") throw new Error("keep theme cycle")
if (themeMode.themeCycle.minutes !== 15) throw new Error("theme minutes")
if (!themeMode.themeCycle.wallpaperEnabled) throw new Error("nested wallpaper flag")
const wpOnly = m.themeWallpaperPaths([{ slug: "nord", backgrounds: ["/a.png", "/b.png"] }], "nord")
if (wpOnly.join() !== "/a.png,/b.png") throw new Error("theme wallpaper paths")
const rulesMode = m.normalizeConfig({ schedule: { mode: "rules", enabled: true }, wallpaperCycle: { enabled: true } })
if (rulesMode.wallpaperCycle.enabled) throw new Error("timed mode disables wallpaper cycle")
if (m.cycleIntervalMs(5, 10, 5) !== 10000) throw new Error("seconds override")
if (m.cycleIntervalMs(2, 0, 30) !== 120000) throw new Error("minutes when no seconds")
const cycleThemes = [{ slug: "nord" }, { slug: "gruv" }, { slug: "rose" }]
const added = m.cycleSlugs({ favorites: ["nord", "gruv", "rose"], hidden: [] }, cycleThemes, "favorites")
if (added.join() !== "nord,gruv,rose") throw new Error("cycle includes new favorites")
const synced = m.syncThemeCycleState(
  { schedule: { mode: "themes" }, themeCycle: { folderId: "favorites", lastSlug: "gone" }, favorites: ["gruv", "rose"] },
  cycleThemes,
  "gruv"
)
if (synced.themeCycle.lastSlug !== "gruv") throw new Error("drop lastSlug not in folder")
const goneFolder = m.syncThemeCycleState(
  { schedule: { mode: "themes" }, themeCycle: { folderId: "folder-9", lastSlug: "nord" }, folders: [] },
  cycleThemes,
  "nord"
)
if (goneFolder.themeCycle.folderId !== "") throw new Error("clear deleted cycle folder")
const timedWp = m.normalizeConfig({
  schedule: { mode: "rules", enabled: true, rules: [{ id: "rule-1", time: "00:00", theme: "nord", enabled: true, wallpaperEnabled: true, wallpaperMinutes: 7 }] }
})
const spec = m.activeWallpaperSpec(timedWp, "day", 0)
if (!spec.on || spec.store !== "rule" || spec.minutes !== 7 || spec.theme !== "nord") throw new Error("timed theme wallpaper spec " + JSON.stringify(spec))
const sunWp = m.normalizeConfig({
  schedule: { mode: "sun", sun: { enabled: true, day: "nord", night: "gruv", dayWallpaperEnabled: true, dayWallpaperMinutes: 3 } }
})
const sunSpec = m.activeWallpaperSpec(sunWp, "day", 0)
if (!sunSpec.on || sunSpec.store !== "sun-day" || sunSpec.minutes !== 3) throw new Error("sun wallpaper spec")
if (m.activeWallpaperSpec(sunWp, "night", 0).on) throw new Error("night wallpaper off")
if (!m.isScheduleActive({ schedule: { mode: "rules", enabled: true } })) throw new Error("rules active")
if (m.isScheduleActive({ schedule: { mode: "off" } })) throw new Error("off not active")
if (m.scheduleActiveLabel({ schedule: { mode: "rules", enabled: true } }) !== "Timed Themes") throw new Error("active label")
const stoppedWp = m.clearSchedule({
  schedule: { mode: "wallpapers" },
  wallpaperCycle: { enabled: true, minutes: 1, lastAt: 99 },
  recents: ["nord"]
})
if (stoppedWp.schedule.mode !== "off") throw new Error("clear wallpapers mode")
if (stoppedWp.wallpaperCycle.enabled) throw new Error("clear wallpaper cycle flag")
if (m.isScheduleActive(stoppedWp)) throw new Error("cleared schedule still active")
if (m.activeWallpaperSpec({ schedule: { mode: "wallpapers" } }, "day").on !== true)
  throw new Error("wallpaper cycle spec on")
if (m.activeWallpaperSpec(stoppedWp, "day").on) throw new Error("cleared wallpaper spec still on")
const nestedWp = m.normalizeConfig({
  schedule: { mode: "themes" },
  themeCycle: { wallpaperEnabled: true, wallpaperMinutes: 2 }
})
if (!m.activeWallpaperSpec(nestedWp, "day").on) throw new Error("nested theme-cycle wallpaper spec")
if (m.activeWallpaperSpec(m.clearSchedule(nestedWp), "day").on)
  throw new Error("clear nested wallpaper spec")
const folderThemes = [{ slug: "gruv", name: "Gruv" }, { slug: "rose", name: "Rose" }]
const folderRule = m.normalizeConfig({
  schedule: {
    mode: "rules",
    enabled: true,
    rules: [{ id: "rule-1", time: "00:00", theme: "nord", folderId: "favorites", enabled: true, wallpaperEnabled: true, wallpaperMinutes: 4, cycleMinutes: 12 }]
  },
  favorites: ["gruv", "rose"]
})
if (folderRule.schedule.rules[0].theme !== "") throw new Error("folder row clears theme")
if (folderRule.schedule.rules[0].folderId !== "favorites") throw new Error("keep folder target")
if (folderRule.schedule.rules[0].cycleMinutes !== 12) throw new Error("folder cycle minutes")
if (!m.activeRule(folderRule.schedule.rules, 0)) throw new Error("folder row inactive")
const folderWp = m.activeWallpaperSpec(folderRule, "day", 0)
if (!folderWp.on || folderWp.theme !== "") throw new Error("folder wallpaper does not pin a slug " + JSON.stringify(folderWp))
const folderCycle = m.activeFolderCycle(folderRule, "day", 0)
if (!folderCycle.on || folderCycle.folderId !== "favorites" || folderCycle.minutes !== 12) throw new Error("folder cycle spec")
if (m.folderHoldSlug(folderRule, folderThemes, "favorites", "", "rose") !== "rose") throw new Error("hold current folder theme")
if (m.folderHoldSlug(folderRule, folderThemes, "favorites", "gruv", "rose") !== "gruv") throw new Error("hold last folder theme")
const stampedFolder = m.stampFolderCycle(folderRule, folderCycle, { lastSlug: "gruv", cycleLastAt: 50, resetWallpaper: true })
if (stampedFolder.schedule.rules[0].lastSlug !== "gruv" || stampedFolder.schedule.rules[0].cycleLastAt !== 50)
  throw new Error("stamp folder cycle")
if (stampedFolder.schedule.rules[0].wallpaperLastAt !== 50) throw new Error("folder advance resets wallpaper")
const droppedRecent = m.normalizeConfig({ schedule: { rules: [{ id: "rule-1", time: "01:00", folderId: "recents" }] } })
if (droppedRecent.schedule.rules[0].folderId !== "") throw new Error("recents is not a clock folder")
if (m.activeRule(droppedRecent.schedule.rules, 0)) throw new Error("empty target stayed active")
const sunFolder = m.normalizeConfig({
  schedule: { mode: "sun", sun: { enabled: true, day: "nord", dayFolderId: "stock", dayCycleMinutes: 15, dayWallpaperEnabled: true } }
})
if (sunFolder.schedule.sun.day !== "" || sunFolder.schedule.sun.dayFolderId !== "stock" || sunFolder.schedule.sun.dayCycleMinutes !== 15)
  throw new Error("sun day folder")
const sunCycle = m.activeFolderCycle(sunFolder, "day", 0)
if (!sunCycle.on || sunCycle.folderId !== "stock") throw new Error("sun folder cycle")
if (m.activeWallpaperSpec(sunFolder, "day", 0).theme !== "") throw new Error("sun folder wallpaper pinned a theme")
const goneScheduleFolder = m.syncScheduleFolders({
  schedule: { rules: [{ id: "rule-1", time: "01:00", folderId: "folder-9" }] },
  folders: []
})
if (goneScheduleFolder.schedule.rules[0].folderId !== "") throw new Error("clear deleted schedule folder")
const scheduleFolders = m.scheduleFolderChoices({ sectionOrder: ["favorites", "recents", "added", "user", "stock"] })
if (scheduleFolders.some(function(row) { return row.id === "recents" || row.id === "added" })) throw new Error("clock folders include shifting lists")
if (!scheduleFolders.some(function(row) { return row.id === "favorites" })) throw new Error("clock folders keep favorites")
const targetThemes = [
  { slug: "nord", name: "Nord", source: "stock" },
  { slug: "rose", name: "Rose Pine", source: "user" },
  { slug: "hidden-one", name: "Hidden", source: "user" }
]
const targetCfg = m.normalizeConfig({
  favorites: ["rose"],
  hidden: ["hidden-one"],
  sectionOrder: ["favorites", "recents", "added", "user", "stock"],
  collapsed: { favorites: true, user: false }
})
const targetClosed = m.scheduleTargetRows(targetCfg, targetThemes, "", { favorites: false, user: true, stock: false })
if (targetClosed[0].kind !== "random") throw new Error("target list starts with random")
const fav = targetClosed.find(function(row) { return row.kind === "folder" && row.id === "favorites" })
if (!fav || fav.expanded || fav.count !== 1) throw new Error("closed favorite folder")
if (targetClosed.some(function(row) { return row.kind === "theme" && row.id === "favorites" })) throw new Error("closed folder leaked themes")
if (targetClosed.some(function(row) { return row.id === "recents" || row.id === "added" })) throw new Error("target list includes shifting folders")
const targetOpen = m.scheduleTargetRows(targetCfg, targetThemes, "", { favorites: true })
const favTheme = targetOpen.find(function(row) { return row.kind === "theme" && row.slug === "rose" && row.id === "favorites" })
if (!favTheme) throw new Error("open folder lists its theme")
const targetSearch = m.scheduleTargetRows(targetCfg, targetThemes, "nord", {})
const stock = targetSearch.find(function(row) { return row.kind === "folder" && row.id === "stock" })
if (!stock || !stock.expanded) throw new Error("search opens the matching folder")
if (!targetSearch.some(function(row) { return row.kind === "theme" && row.slug === "nord" })) throw new Error("search lists the theme")
if (targetSearch.some(function(row) { return row.slug === "rose" || row.slug === "hidden-one" })) throw new Error("search kept other themes")
if (!m.isLivePath("/themes/sakura/clip.mp4")) throw new Error("mp4 is live")
if (m.isLivePath("/themes/sakura/still.jpg")) throw new Error("jpg is live")
if (!m.isAnimatedImagePath("/themes/sakura/loop.gif")) throw new Error("gif is animated image")
if (m.isAnimatedImagePath("/themes/sakura/still.jpg")) throw new Error("jpg is not animated image")
const posted = m.boundCatalog([{
  slug: "nord",
  name: "Nord",
  current: true,
  currentBackground: "/state/current/backgrounds/still.jpg",
  backgrounds: ["/themes/nord/clip.mp4", "/themes/nord/still.jpg", "/themes/nord/anim.gif"],
  backgroundPosters: {
    "/themes/nord/clip.mp4": "/cache/clip.jpg",
    "../clip.mp4": "/cache/bad.jpg",
    "/themes/nord/still.jpg": "/cache/still.jpg"
  },
  backgroundLoops: {
    "/themes/nord/still.jpg": "/themes/nord/loops/still.mp4",
    "/state/current/backgrounds/still.jpg": "/state/current/backgrounds/loops/still.mp4",
    "../bad.jpg": "/themes/nord/loops/bad.mp4",
    "/themes/nord/still.jpg.other": "/themes/nord/loops/other.mp4",
    "/themes/nord/anim.gif": "/themes/nord/loops/not-video.png"
  },
  backgroundIntros: {
    "/themes/nord/still.jpg": "/themes/nord/intros/still.mp4",
    "../bad.jpg": "/themes/nord/intros/bad.mp4",
    "/themes/nord/anim.gif": "/themes/nord/intros/not-video.jpg"
  }
}])
if (posted[0].backgroundPosters["/themes/nord/clip.mp4"] !== "/cache/clip.jpg") throw new Error("keep live poster")
if (posted[0].backgroundPosters["../clip.mp4"] || posted[0].backgroundPosters["/themes/nord/still.jpg"])
  throw new Error("drop bad posters")
if (posted[0].backgroundLoops["/themes/nord/still.jpg"] !== "/themes/nord/loops/still.mp4") throw new Error("keep paired loop")
if (posted[0].backgroundLoops["/state/current/backgrounds/still.jpg"] !== "/state/current/backgrounds/loops/still.mp4")
  throw new Error("keep current background loop")
if (posted[0].backgroundLoops["../bad.jpg"] || posted[0].backgroundLoops["/themes/nord/still.jpg.other"] || posted[0].backgroundLoops["/themes/nord/anim.gif"])
  throw new Error("drop bad loops")
if (posted[0].backgroundIntros["/themes/nord/still.jpg"] !== "/themes/nord/intros/still.mp4") throw new Error("keep paired intro")
if (posted[0].backgroundIntros["../bad.jpg"] || posted[0].backgroundIntros["/themes/nord/anim.gif"])
  throw new Error("drop bad intros")
if (m.liveVideoPath(posted[0], "/themes/nord/clip.mp4") !== "/themes/nord/clip.mp4") throw new Error("direct video path")
if (m.liveVideoPath(posted[0], "/themes/nord/still.jpg") !== "/themes/nord/loops/still.mp4") throw new Error("paired loop video path")
if (m.introVideoPath(posted[0], "/themes/nord/still.jpg") !== "/themes/nord/intros/still.mp4") throw new Error("paired intro video path")
if (m.introVideoPath(posted[0], "/themes/nord/clip.mp4") !== "") throw new Error("no intro for clip")
if (m.liveVideoPath(posted[0], "/themes/nord/anim.gif") !== "") throw new Error("gif has no video path")
if (!m.isAnimatedBackground(posted[0], "/themes/nord/clip.mp4")) throw new Error("video is animated")
if (!m.isAnimatedBackground(posted[0], "/themes/nord/still.jpg")) throw new Error("paired loop is animated")
if (!m.isAnimatedBackground(posted[0], "/themes/nord/anim.gif")) throw new Error("gif is animated")
if (m.isAnimatedBackground(posted[0], "/themes/nord/plain.jpg")) throw new Error("plain jpg is not animated")
if (stoppedWp.recents.join() !== "nord") throw new Error("clear keeps recents")
const stoppedSun = m.clearSchedule({ schedule: { mode: "sun", sun: { enabled: true, day: "nord" } } })
if (stoppedSun.schedule.mode !== "off" || stoppedSun.schedule.sun.enabled) throw new Error("clear sun")
const stoppedRules = m.clearSchedule({ schedule: { mode: "rules", enabled: true, rules: [{ id: "rule-1", time: "07:00", theme: "nord" }] } })
if (stoppedRules.schedule.mode !== "off" || stoppedRules.schedule.enabled) throw new Error("clear rules")
if (stoppedRules.schedule.rules.length !== 1) throw new Error("clear keeps rules")
const stoppedThemes = m.clearSchedule({ schedule: { mode: "themes" }, themeCycle: { folderId: "favorites", minutes: 2 } })
if (stoppedThemes.schedule.mode !== "off") throw new Error("clear theme cycle")
if (stoppedThemes.themeCycle.folderId !== "favorites") throw new Error("clear keeps theme cycle folder")
const keptMin = m.normalizeConfig({
  schedule: { mode: "rules", enabled: true, rules: [{ id: "rule-1", time: "07:00", theme: "nord", wallpaperEnabled: false, wallpaperMinutes: 11 }] }
})
if (keptMin.schedule.rules[0].wallpaperMinutes !== 11) throw new Error("keep wallpaper minutes while off")
const themed = { slug: "nord", preview: "/stock.png", backgrounds: ["/a.png", "/b.png"] }
const cfgDef = m.normalizeConfig({ defaultWallpapers: { nord: "/b.png" } })
if (m.defaultWallpaper(cfgDef, themed) !== "/b.png") throw new Error("default wallpaper")
if (m.applyDefaultPreviews([themed], cfgDef)[0].preview !== "/b.png") throw new Error("preview uses default")
const already = m.applyDefaultPreviews(
  [{ slug: "nord", preview: "/b.png", thumbnail: "/cache/sel.jpg", backgrounds: ["/a.png", "/b.png"] }],
  cfgDef
)
if (already[0].thumbnail !== "/cache/sel.jpg") throw new Error("keep jpeg thumb when preview is default")
const switched = m.applyDefaultPreviews(
  [{ slug: "nord", preview: "/stock.png", thumbnail: "/cache/old.jpg", backgrounds: ["/a.png", "/b.png"] }],
  cfgDef
)
if (switched[0].preview !== "/b.png" || switched[0].thumbnail !== "/b.png") throw new Error("new default until thumb exists")
const prunedDef = m.pruneConfig({ defaultWallpapers: { nord: "/missing.png", gone: "/a.png" } }, [themed])
if (prunedDef.defaultWallpapers.nord || prunedDef.defaultWallpapers.gone) throw new Error("prune bad defaults")
const many = []
for (let i = 0; i < 300; i++) {
  const bgs = []
  for (let j = 0; j < 60; j++) bgs.push("/bg" + j + ".png")
  many.push({ slug: "t" + i, name: "n".repeat(200), backgrounds: bgs })
}
const capped = m.boundCatalog(many)
if (capped.length !== 256) throw new Error("bound catalog length " + capped.length)
if (capped[0].name.length > 80) throw new Error("bound name")
if (capped[0].backgrounds.length !== 48) throw new Error("bound bgs " + capped[0].backgrounds.length)
if (m.activeWallpaperSpec(keptMin, "day", 8 * 60).on) throw new Error("wallpaper off while rule wallpaper disabled")
const expanded = m.normalizeConfig(Object.assign({}, withRecents, { collapsed: { recents: false } }))
const expRows = m.flatten(themes, expanded, "all", "")
if (!expRows.some(r => r.rowType === "theme" && r.section === "recents" && r.slug === "nord")) throw new Error("expand recents")

const hiddenCfg = m.normalizeConfig({ hidden: ["nord"], folders: [{ id: "dark", name: "Dark", themes: ["nord"] }] })
const hiddenRows = m.flatten(themes, hiddenCfg, "hidden", "")
if (!hiddenRows.some(r => r.rowType === "theme" && r.slug === "nord")) throw new Error("hidden-in-folder must appear")
const both = m.flatten(themes, pruned, "all", "")
if (!both.some(r => r.rowType === "theme" && r.section === "stock" && r.slug === "nord")) throw new Error("folder member still in stock")
if (!both.some(r => r.rowType === "theme" && r.section === "dark" && r.slug === "nord")) throw new Error("folder member in folder")
const known = { nord: true, white: true, "sakura-mochi": true }
const withWhite = m.addSlugToFolder(pruned, "dark", "white")
if (withWhite.folders[0].themes.indexOf("white") < 0 || withWhite.folders[0].themes.indexOf("nord") < 0)
  throw new Error("add keeps existing and appends")
if (m.foldersForSlug(withWhite, "white").join() !== "dark") throw new Error("foldersForSlug")
const dropped = m.dropSlugFromFolder(withWhite, "dark", "nord")
if (dropped.folders[0].themes.indexOf("nord") >= 0 || dropped.folders[0].themes.indexOf("white") < 0)
  throw new Error("drop one keeps others")
const replaced = m.replaceFolderThemes(pruned, "dark", ["white", "nord", "nord", "../x"], known)
if (replaced.folders[0].themes.join() !== "white,nord") throw new Error("replace folder themes " + replaced.folders[0].themes.join())
const twoFolders = m.normalizeConfig({
  folders: [
    { id: "dark", name: "Dark", themes: ["nord"] },
    { id: "light", name: "Light", themes: [] }
  ]
})
const inTwo = m.setThemeFolders(twoFolders, "nord", ["dark", "light"])
if (m.foldersForSlug(inTwo, "nord").join() !== "dark,light") throw new Error("theme in two folders")
const unchecked = m.setThemeFolders(inTwo, "nord", ["light"])
if (m.foldersForSlug(unchecked, "nord").join() !== "light") throw new Error("uncheck removes folder")

if (m.currentPeriod({ schedule: { mode: "off" } }, "day", 8 * 60) !== "") throw new Error("off period")
const clockCfg = { schedule: { mode: "clock", dayAt: "07:00", nightAt: "19:00", day: "white", night: "nord" } }
if (m.currentPeriod(clockCfg, "night", 8 * 60) !== "rule-day") throw new Error("clock active rule " + m.currentPeriod(clockCfg, "night", 8 * 60))
if (m.currentPeriod({ schedule: { mode: "sun", day: "white", night: "nord" } }, "night", 8 * 60) !== "night") throw new Error("sun period")
const multi = m.normalizeConfig({
  schedule: {
    enabled: true,
    rules: [
      { id: "a", time: "06:00", theme: "white" },
      { id: "b", time: "12:00", theme: "nord" },
      { id: "c", time: "22:00", theme: "sakura-mochi" }
    ]
  }
})
if (m.activeRule(multi.schedule.rules, 13 * 60).id !== "b") throw new Error("midday rule")
if (m.activeRule(multi.schedule.rules, 23 * 60).id !== "c") throw new Error("late rule")
if (m.activeRule(multi.schedule.rules, 1 * 60).id !== "c") throw new Error("overnight wraps to last")
const moved = m.moveFolderIds(
  [{ id: "one", name: "One", themes: [] }, { id: "two", name: "Two", themes: [] }, { id: "three", name: "Three", themes: [] }],
  "three",
  "one"
)
if (moved.map(f => f.id).join() !== "three,one,two") throw new Error("drag reorder " + moved.map(f => f.id).join())
if (m.themeSlugForBackground([{ slug: "nord", backgrounds: ["/tmp/a.png"] }], "/tmp/a.png") !== "nord") throw new Error("bg theme")
if (m.parseTimeInput("7pm") !== "19:00") throw new Error("parse 7pm")
if (m.parseTimeInput("7:15 AM") !== "07:15") throw new Error("parse 7:15 am")
if (m.parseTimeInput("19:30") !== "19:30") throw new Error("parse 24h")
if (m.parseTimeInput("25:00") !== "") throw new Error("reject bad hour")
if (m.formatTimeDisplay("19:00", true) !== "7:00 PM") throw new Error("format 12h " + m.formatTimeDisplay("19:00", true))
if (m.formatTimeDisplay("19:00", false) !== "19:00") throw new Error("format 24h")
if (m.formatHourMinute("19:00", true) !== "7:00") throw new Error("hour minute")
if (!m.hourIsPm("19:00") || m.hourIsPm("07:00")) throw new Error("hourIsPm")
if (m.applyMeridiem("07:00", true) !== "19:00") throw new Error("apply pm")
if (m.applyMeridiem("19:00", false) !== "07:00") throw new Error("apply am")
if (m.parseClockTime("7:15", true, true) !== "19:15") throw new Error("parse clock pm")
if (m.parseClockTime("19:15", false, false) !== "19:15") throw new Error("parse clock 24")
if (m.minutesOf("07:00") >= m.minutesOf("19:30")) throw new Error("minutesOf order")
const pickRec = m.pickerSections({ recents: ["nord"], picker: { includeRecents: true, includeFavorites: false } }, themes)
if (!pickRec.some(s => s.id === "recents" && s.themes.indexOf("nord") >= 0)) throw new Error("recents picker section")
if (!m.fuzzyMatch("skm", "Sakura Mochi", "sakura-mochi")) throw new Error("fuzzy skm")
if (!m.fuzzyMatch("tokyo", "Tokyo Night", "tokyo-night")) throw new Error("fuzzy tokyo")
if (m.fuzzyMatch("zzzz", "Nord", "nord")) throw new Error("fuzzy miss")
const freshPick = m.normalizeConfig({})
if (freshPick.picker.replaceDefault !== false) throw new Error("fresh picker replaceDefault must default off")
if (m.defaultConfig().picker.replaceDefault !== false) throw new Error("defaultConfig replaceDefault must default off")
if (m.normalizeConfig({ picker: { replaceDefault: true } }).picker.replaceDefault !== true) throw new Error("keep explicit replaceDefault on")
if (freshPick.picker.defaultFolder !== "all") throw new Error("fresh picker folder " + freshPick.picker.defaultFolder)
if (!freshPick.picker.includeStock || !freshPick.picker.includeUser) throw new Error("fresh picker includes stock/user")
const keptOff = m.normalizeConfig({ picker: { includeStock: false, includeUser: false, defaultFolder: "favorites" } })
if (keptOff.picker.includeStock || keptOff.picker.includeUser) throw new Error("keep picker includes off")
if (keptOff.picker.defaultFolder !== "favorites") throw new Error("keep picker folder")
if (m.normalizeHex("#89B4FA") !== "#89b4fa") throw new Error("hex lower")
if (m.normalizeHex("aabbcc") !== "#aabbcc") throw new Error("hex hash")
if (m.normalizeHex("#abc") !== "#abc") throw new Error("hex short")
if (m.normalizeHex("not-a-color") !== "") throw new Error("hex reject")
if (m.colorFor("") !== "transparent") throw new Error("colorFor empty")
if (m.colorKeys().join() !== "accent,background,foreground,red,orange,yellow,green,cyan,blue,magenta")
  throw new Error("color keys")
const pal = m.paletteText({ accent: "#89B4FA", background: "1e1e2e", red: "nope", green: "" })
if (pal !== "accent = \"#89b4fa\"\nbackground = \"#1e1e2e\"") throw new Error("palette text " + pal)
if (m.paletteLines({}).length !== 0) throw new Error("empty palette")
if (!m.canDeleteFromOs({ slug: "sakura-mochi", source: "user" }, "nord")) throw new Error("delete user")
if (m.canDeleteFromOs({ slug: "nord", source: "stock" }, "sakura-mochi")) throw new Error("no delete stock")
if (m.canDeleteFromOs({ slug: "sakura-mochi", source: "user" }, "sakura-mochi")) throw new Error("no delete current")
const droppedTheme = m.dropThemeFromConfig({
  favorites: ["sakura-mochi", "nord"],
  recents: ["sakura-mochi"],
  hidden: ["sakura-mochi"],
  folders: [{ id: "dark", name: "Dark", themes: ["sakura-mochi", "nord"] }],
  picker: { lastSlug: "sakura-mochi" },
  defaultWallpapers: { "sakura-mochi": "/a.png", nord: "/b.png" },
  schedule: { day: "sakura-mochi", night: "nord", rules: [{ theme: "sakura-mochi" }], sun: { day: "sakura-mochi", night: "nord" } },
  themeCycle: { lastSlug: "sakura-mochi" }
}, "sakura-mochi")
if (droppedTheme.favorites.join() !== "nord") throw new Error("drop favorites")
if (droppedTheme.folders[0].themes.join() !== "nord") throw new Error("drop folder")
if (droppedTheme.picker.lastSlug !== "") throw new Error("drop picker")
if (droppedTheme.defaultWallpapers["sakura-mochi"] || !droppedTheme.defaultWallpapers.nord) throw new Error("drop defaults")
if (droppedTheme.schedule.day !== "" || droppedTheme.themeCycle.lastSlug !== "") throw new Error("drop schedule")
if (m.parseGitUpdateLine("{not json")) throw new Error("bad json")
if (m.parseGitUpdateLine(JSON.stringify({ event: "start", total: 2 })).total !== 2) throw new Error("start total")
const upd = m.parseGitUpdateLine(JSON.stringify({ event: "theme", slug: "nord", status: "available", detail: "HEAD abc origin def" }))
if (!upd || upd.slug !== "nord" || upd.status !== "available") throw new Error("theme line")
if (m.parseGitUpdateLine(JSON.stringify({ event: "theme", slug: "nord", status: "updated" }))) throw new Error("reject apply status")
if (m.parseGitUpdateLine(JSON.stringify({ event: "theme", slug: "../x", status: "available" }))) throw new Error("reject bad slug")
if (!m.hasGitThemes([{ slug: "nord", git: true }]) || m.hasGitThemes([{ slug: "nord" }])) throw new Error("hasGit")
if (m.gitUpdateSummary([]) !== "No git-installed user themes to check.") throw new Error("empty summary")
if (m.gitUpdateSummary([{ status: "available" }, { status: "current" }, { status: "failed" }]).indexOf("failed") < 0)
  throw new Error("summary mix")
if (m.gitUpdateSummary([{ status: "available" }]).indexOf("update available") < 0) throw new Error("available summary")

if (m.normalizeConfig({}).collapsed.added !== true) throw new Error("added collapsed by default")
if (m.normalizeConfig({ collapsed: { added: false } }).collapsed.added !== false) throw new Error("added can expand")
if (m.normalizeConfig({}).sectionOrder.join() !== "favorites,recents,added,user,stock")
  throw new Error("default section order")
if (m.normalizeConfig({}).picker.includeAdded) throw new Error("added picker off")
if (!m.isReservedSection("added")) throw new Error("added reserved")
if (!m.isReorderableSection("added")) throw new Error("added reorderable")
const keptAdded = m.normalizeConfig({ sectionOrder: ["favorites", "user", "added", "recents", "stock"] })
if (keptAdded.sectionOrder.join() !== "favorites,user,added,recents,stock")
  throw new Error("keep added place " + keptAdded.sectionOrder.join())
const stamped = [
  { slug: "sakura-mochi", name: "Sakura Mochi", source: "user", added: 300 },
  { slug: "nord", name: "Nord", source: "stock", added: 200 },
  { slug: "white", name: "White", source: "stock", added: 100 }
]
const addedOpen = m.flatten(stamped, m.normalizeConfig({ collapsed: { added: false, recents: true } }), "all", "")
const addedThemes = addedOpen.filter(r => r.rowType === "theme" && r.section === "added").map(r => r.slug)
if (addedThemes.join() !== "sakura-mochi,nord,white") throw new Error("added order " + addedThemes.join())
const addedHeader = addedOpen.find(r => r.id === "added")
if (!addedHeader || addedHeader.title !== "Recently added" || addedHeader.collapsed || addedHeader.themeCount !== 3)
  throw new Error("added header")
const addedClosed = m.flatten(stamped, m.normalizeConfig({}), "all", "")
if (!addedClosed.find(r => r.id === "added" && r.collapsed === true)) throw new Error("added starts collapsed")
if (addedClosed.some(r => r.rowType === "theme" && r.section === "added")) throw new Error("collapsed added hides themes")
const addedIds = addedClosed.filter(r => r.rowType === "header").map(r => r.id)
if (addedIds.join() !== "favorites,recents,added,user,stock") throw new Error("added after recents " + addedIds.join())
const manyAdded = []
for (let i = 0; i < 25; i++) manyAdded.push({ slug: "t" + i, name: "T " + i, source: "user", added: i + 1 })
const cap = m.flatten(manyAdded, m.normalizeConfig({ collapsed: { added: false } }), "all", "")
const capSlugs = cap.filter(r => r.rowType === "theme" && r.section === "added").map(r => r.slug)
if (capSlugs.length !== 20) throw new Error("added cap " + capSlugs.length)
if (capSlugs[0] !== "t24" || capSlugs[19] !== "t5") throw new Error("added newest first " + capSlugs[0] + ".." + capSlugs[19])
const ties = [
  { slug: "b", name: "B", source: "user", added: 5 },
  { slug: "a", name: "A", source: "user", added: 5 },
  { slug: "hidden-one", name: "Hidden", source: "user", added: 9 }
]
const tieRows = m.flatten(ties, m.normalizeConfig({ collapsed: { added: false }, hidden: ["hidden-one"] }), "all", "")
  .filter(r => r.section === "added" && r.rowType === "theme").map(r => r.slug)
if (tieRows.join() !== "a,b") throw new Error("tie break " + tieRows.join())
const crowd = [{ slug: "old", name: "Old", source: "user", added: 1 }]
for (let i = 0; i < 19; i++) crowd.push({ slug: "n" + i, name: "N" + i, source: "user", added: 10 + i })
crowd.push({ slug: "secret", name: "Secret", source: "user", added: 100 })
const crowdSlugs = m.flatten(crowd, m.normalizeConfig({ collapsed: { added: false }, hidden: ["secret"] }), "all", "")
  .filter(r => r.section === "added" && r.rowType === "theme").map(r => r.slug)
if (crowdSlugs.length !== 20 || crowdSlugs.indexOf("old") < 0 || crowdSlugs.indexOf("secret") >= 0)
  throw new Error("hidden must not take an added slot " + crowdSlugs.join())
const stampedBound = m.boundCatalog([{ slug: "nord", name: "Nord", added: 12.9 }, { slug: "nope", name: "Nope", added: "x" }])
if (stampedBound[0].added !== 12 || stampedBound[1].added !== 0) throw new Error("bound added " + stampedBound.map(t => t.added).join())
const pickAdded = m.pickerSections({
  picker: { includeAdded: true, includeFavorites: false, includeUser: false, includeStock: false, includeRecents: false, defaultFolder: "added" }
}, stamped)
if (!pickAdded.some(s => s.id === "added" && s.themes[0] === "sakura-mochi" && s.themes.length === 3))
  throw new Error("picker added")
const searched = m.flatten(stamped, m.normalizeConfig({}), "all", "no-such-theme")
if (!searched.some(r => r.id === "added")) throw new Error("added header stays while searching")
if (m.slugifyThemeName("  Bloom Protocol ") !== "bloom-protocol") throw new Error("slugify name")
if (m.slugifyThemeName("..") !== "") throw new Error("slugify dots")
if (m.slugifyThemeName("foo/../../bar") !== "") throw new Error("slugify reject")
if (m.slugifyThemeName("../etc") !== "etc") throw new Error("slugify strip")
if (m.themeTitle("bloom-protocol") !== "Bloom Protocol") throw new Error("theme title")
if (!m.canRenameTheme({ slug: "bloom", source: "user" })) throw new Error("rename user")
if (m.canRenameTheme({ slug: "nord", source: "stock" })) throw new Error("no rename stock")
const renamed = m.renameSlugInConfig({
  favorites: ["old-theme", "nord"],
  folders: [{ id: "dark", name: "Dark", themes: ["old-theme"] }],
  defaultWallpapers: { "old-theme": "/home/caleb/themes/old-theme/backgrounds/a.jpg" },
  schedule: { day: "old-theme", night: "nord" },
  picker: { lastSlug: "old-theme" }
}, "old-theme", "new-theme")
if (renamed.favorites.join() !== "new-theme,nord") throw new Error("rename favorites")
if (renamed.folders[0].themes.join() !== "new-theme") throw new Error("rename folder")
if (renamed.schedule.day !== "new-theme" || renamed.picker.lastSlug !== "new-theme") throw new Error("rename schedule")
const rewritten = m.rewriteConfigPaths(renamed, [{ from: "/home/caleb/themes/old-theme", to: "/home/caleb/themes/new-theme" }])
if (rewritten.defaultWallpapers["new-theme"] !== "/home/caleb/themes/new-theme/backgrounds/a.jpg")
  throw new Error("rewrite wallpaper " + rewritten.defaultWallpapers["new-theme"])
if (m.mapRewrittenPath("/etc/passwd", [{ from: "/etc", to: "/tmp" }]) !== "/etc/passwd") throw new Error("short rewrite refused")
const droppedBg = m.dropBackgroundPath({ defaultWallpapers: { nord: "/a.jpg", white: "/b.jpg" }, wallpaperCycle: { lastPath: "/a.jpg" } }, "/a.jpg")
if (droppedBg.defaultWallpapers.nord || droppedBg.defaultWallpapers.white !== "/b.jpg") throw new Error("drop one wallpaper")
if (droppedBg.wallpaperCycle.lastPath !== "") throw new Error("drop cycle path")
const ownedTheme = { ownedBackgrounds: ["/mine.jpg"], backgrounds: ["/mine.jpg", "/stock.jpg"] }
if (!m.backgroundOwned(ownedTheme, "/mine.jpg") || m.backgroundOwned(ownedTheme, "/stock.jpg")) throw new Error("owned flag")
const boundedOwned = m.boundCatalog([{ slug: "nord", name: "Nord", backgrounds: ["/mine.jpg"], ownedBackgrounds: ["/mine.jpg", "/nope.jpg", "../x"] }])
if (boundedOwned[0].ownedBackgrounds.join() !== "/mine.jpg") throw new Error("bound owned")
const appBounded = m.boundCatalog([{ slug: "nord", name: "Nord", appPreview: "/themes/nord/preview.png", backgrounds: ["/a.jpg"] }])
if (appBounded[0].appPreview !== "/themes/nord/preview.png") throw new Error("keep app preview")
const appDropped = m.boundCatalog([{ slug: "nord", name: "Nord", appPreview: "../preview.png" }])
if (appDropped[0].appPreview !== "") throw new Error("drop app preview traversal")
const tool = m.parseToolResult(JSON.stringify({ ok: true, from: "old-theme", to: "new-theme", rewrites: [{ from: "/home/caleb/themes/old-theme", to: "/home/caleb/themes/new-theme" }] }))
if (!tool || !tool.ok || tool.rewrites.length !== 1) throw new Error("tool result")
if (m.toolErrorText({ error: "not-owned" }).indexOf("copied") < 0) throw new Error("owned error text")
const destThemes = [
  { slug: "sakura-mochi", name: "Sakura Mochi", source: "user" },
  { slug: "nord", name: "Nord", source: "stock" },
  { slug: "white", name: "White", source: "stock" },
  { slug: "aether", name: "Aether", source: "user" }
]
const destCfg = m.normalizeConfig({
  favorites: ["nord"],
  recents: ["white"],
  hidden: ["white"],
  folders: [{ id: "dark", name: "Dark", themes: ["sakura-mochi", "nord"] }],
  collapsed: { stock: true, dark: false, favorites: false, recents: true, user: false },
  sectionOrder: ["favorites", "recents", "added", "dark", "user", "stock"]
})
const dest = m.destinationRows(destThemes, destCfg, "aether", "")
const destHeaders = dest.filter(r => r.rowType === "header").map(r => r.id)
if (destHeaders.join() !== "favorites,dark,user,stock") throw new Error("dest sections " + destHeaders.join())
if (dest.some(r => r.slug === "aether" || r.slug === "white")) throw new Error("dest excludes source and hidden")
if (!dest.find(r => r.id === "stock" && r.collapsed === true)) throw new Error("dest stock collapsed")
if (dest.some(r => r.section === "stock")) throw new Error("collapsed stock hides themes")
if (!dest.some(r => r.section === "dark" && r.slug === "sakura-mochi")) throw new Error("open folder shows theme")
const userOrder = dest.filter(r => r.section === "user").map(r => r.slug)
if (userOrder.join() !== "sakura-mochi") throw new Error("user without excluded " + userOrder.join())
const destSearch = m.destinationRows(destThemes, destCfg, "", "nor")
if (!destSearch.some(r => r.section === "stock" && r.slug === "nord")) throw new Error("search opens collapsed")
if (destSearch.some(r => r.slug === "sakura-mochi")) throw new Error("search filters")
const alpha = m.destinationRows([
  { slug: "sakura-mochi", name: "Sakura Mochi", source: "user" },
  { slug: "aether", name: "Aether", source: "user" }
], m.normalizeConfig({ collapsed: { user: false }, sectionOrder: ["user", "stock"] }), "", "")
  .filter(r => r.section === "user").map(r => r.slug)
if (alpha.join() !== "aether,sakura-mochi") throw new Error("user alpha " + alpha.join())
const noRecents = m.destinationRows(destThemes, m.normalizeConfig({
  recents: ["nord"],
  collapsed: { recents: false, user: false },
  sectionOrder: ["recents", "user"]
}), "", "")
if (noRecents.some(r => r.id === "recents" || r.section === "recents")) throw new Error("dest skips recents")
const nowMs = Date.UTC(2026, 11, 22, 16, 0, 0)
const nowSec = Math.floor(nowMs / 1000)
if (m.formatAddedAgo(0, nowMs) !== "") throw new Error("zero stamp empty")
if (m.formatAddedAgo(nowSec - 15, nowMs) !== "just now") throw new Error("just now")
if (m.formatAddedAgo(nowSec - 5 * 60, nowMs) !== "5m ago") throw new Error("minutes ago")
if (m.formatAddedAgo(nowSec - 3 * 3600, nowMs) !== "3h ago") throw new Error("hours ago")
if (m.formatAddedAgo(nowSec - 4 * 86400, nowMs) !== "4d ago") throw new Error("days ago")
if (!/Nov 7/.test(m.formatAddedAgo(Math.floor(Date.UTC(2026, 10, 7, 12, 0, 0) / 1000), nowMs))) throw new Error("same year date")
if (!/2025/.test(m.formatAddedAgo(Math.floor(Date.UTC(2025, 10, 7, 12, 0, 0) / 1000), nowMs))) throw new Error("prior year date")
console.log("model ok")
