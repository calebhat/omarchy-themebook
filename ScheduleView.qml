pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Commons
import qs.Ui
import "Model.js" as Model

ColumnLayout {
  id: schedulePane
  required property var panel
  readonly property var root: panel
  readonly property var svc: panel.svc
  anchors.fill: parent
  visible: root.mainView === "schedule"
  spacing: Style.space(12)

  RowLayout {
    Layout.fillWidth: true
    Text {
      textFormat: Text.PlainText
      text: "Schedule"
      color: root.fg
      font.family: root.fontFamily
      font.pixelSize: Style.font.title
      font.bold: true
    }
    Item { Layout.fillWidth: true }
    Rectangle {
      visible: !root.isCycleMode()
      width: clockLab.implicitWidth + Style.space(16)
      height: Style.space(26)
      radius: Style.cornerRadius
      color: Util.alpha(root.fg, 0.08)
      Text {
        textFormat: Text.PlainText
        id: clockLab
        anchors.centerIn: parent
        text: root.config.clock12 ? "12-hour" : "24-hour"
        color: root.fg
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }
      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: if (svc) svc.setClock12(!root.config.clock12)
      }
    }
  }
  Text {
    textFormat: Text.PlainText
    visible: !!(svc && svc.otherSchedulerEnabled)
    text: "Another theme scheduler is enabled — ThemeBook stays off."
    color: root.muted
    wrapMode: Text.WordWrap
    Layout.fillWidth: true
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
  }
  Flow {
    Layout.fillWidth: true
    spacing: Style.space(6)
    Repeater {
      model: [
        { id: "off", label: "Off" },
        { id: "rules", label: "Timed Themes" },
        { id: "sun", label: "Sunrise / sunset" },
        { id: "themes", label: "Theme cycle" },
        { id: "wallpapers", label: "Wallpaper cycle" }
      ]
      delegate: Rectangle {
        required property var modelData
        readonly property bool selected: root.scheduleModeId() === modelData.id
        visible: modelData.id !== "sun" || (svc && svc.sunwaitAvailable)
        width: modeRow.implicitWidth + Style.space(16)
        height: Style.space(28)
        radius: Style.cornerRadius
        color: selected ? Util.alpha(root.accent, 0.32) : Util.alpha(root.fg, 0.08)
        border.width: 1
        border.color: selected ? root.accent : Util.alpha(root.fg, 0.14)
        Row {
          id: modeRow
          anchors.centerIn: parent
          spacing: Style.space(6)
          Rectangle {
            width: Style.space(12)
            height: Style.space(12)
            radius: Style.cornerRadius
            color: selected ? root.accent : root.bg
            border.width: 1
            border.color: selected ? root.accent : root.fg
            Text {
              textFormat: Text.PlainText
              anchors.centerIn: parent
              visible: selected
              text: "✓"
              color: root.bg
              font.pixelSize: 9
              font.bold: true
            }
          }
          Text {
            textFormat: Text.PlainText
            text: modelData.label
            color: root.fg
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
            font.bold: selected
          }
        }
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: if (svc) svc.setSchedule({ mode: modelData.id })
        }
      }
    }
  }
  Text {
    textFormat: Text.PlainText
    Layout.fillWidth: true
    wrapMode: Text.WordWrap
    text: root.scheduleModeId() === "off"
      ? "No schedule is running. Choose one type — only one can be on."
      : (root.scheduleModeLabel() + " is on. Choosing another type turns this one off.")
    color: root.muted
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
  }

  Item {
    Layout.fillWidth: true
    Layout.fillHeight: true

    Column {
      id: cyclePane
      visible: root.isCycleMode()
      width: parent.width
      spacing: Style.space(10)

      Text {
        textFormat: Text.PlainText
        width: parent.width
        wrapMode: Text.WordWrap
        text: root.scheduleModeId() === "themes"
          ? "Walks through themes in a folder. Optionally also rotate wallpapers while a theme is current."
          : "Rotates wallpapers of the current theme only. Needs at least two images. Does not change the theme."
        color: root.muted
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }

      Row {
        visible: root.scheduleModeId() === "themes"
        spacing: Style.space(8)
        Text {
          textFormat: Text.PlainText
          anchors.verticalCenter: parent.verticalCenter
          width: 72
          text: "Folder"
          color: root.muted
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
        Rectangle {
          width: Math.max(180, cyclePane.width - 88)
          height: Style.space(32)
          radius: Style.cornerRadius
          color: Util.alpha(root.fg, 0.08)
          border.width: 1
          border.color: Util.alpha(root.fg, 0.14)
          Text {
            textFormat: Text.PlainText
            anchors.fill: parent
            anchors.leftMargin: Style.space(8)
            anchors.rightMargin: Style.space(8)
            elide: Text.ElideRight
            verticalAlignment: Text.AlignVCenter
            text: {
              var id = root.config.themeCycle ? root.config.themeCycle.folderId : ""
              if (!id) return "Choose folder…"
              return Model.sectionDisplayName(root.config, id) || "Choose folder…"
            }
            color: root.fg
            font.family: root.fontFamily
          }
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.cycleFolderPickOpen = true
          }
        }
      }

      Row {
        spacing: Style.space(8)
        Text {
          textFormat: Text.PlainText
          anchors.verticalCenter: parent.verticalCenter
          width: 72
          text: root.scheduleModeId() === "themes" ? "Themes" : "Every"
          color: root.muted
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
        TextField {
          id: cycleMinutesField
          width: 72
          color: root.fg
          font.family: root.fontFamily
          text: root.scheduleModeId() === "themes"
            ? String((root.config.themeCycle && root.config.themeCycle.minutes) || 30)
            : String((root.config.wallpaperCycle && root.config.wallpaperCycle.minutes) || 5)
          inputMethodHints: Qt.ImhDigitsOnly
          onEditingFinished: {
            if (!svc) return
            var n = parseInt(text, 10)
            if (isNaN(n)) n = root.scheduleModeId() === "themes" ? 30 : 5
            if (root.scheduleModeId() === "themes") svc.setThemeCycle({ minutes: n, resetStamp: true })
            else svc.setWallpaperCycle({ minutes: n, resetStamp: true })
          }
          background: Rectangle {
            color: Util.alpha(root.fg, 0.08)
            radius: Style.cornerRadius
            border.width: 1
            border.color: Util.alpha(root.fg, 0.14)
          }
        }
        Text {
          textFormat: Text.PlainText
          anchors.verticalCenter: parent.verticalCenter
          text: "minutes"
          color: root.muted
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
      }

      Rectangle {
        visible: root.scheduleModeId() === "themes"
        width: nestedWpLab.implicitWidth + Style.space(28)
        height: Style.space(28)
        radius: Style.cornerRadius
        color: (root.config.themeCycle && root.config.themeCycle.wallpaperEnabled) ? Util.alpha(root.accent, 0.32) : Util.alpha(root.fg, 0.08)
        border.width: 1
        border.color: (root.config.themeCycle && root.config.themeCycle.wallpaperEnabled) ? root.accent : Util.alpha(root.fg, 0.14)
        Row {
          anchors.centerIn: parent
          spacing: Style.space(6)
          Rectangle {
            width: Style.space(12)
            height: Style.space(12)
            radius: Style.cornerRadius
            color: (root.config.themeCycle && root.config.themeCycle.wallpaperEnabled) ? root.accent : root.bg
            border.width: 1
            border.color: root.fg
            Text {
              textFormat: Text.PlainText
              anchors.centerIn: parent
              visible: !!(root.config.themeCycle && root.config.themeCycle.wallpaperEnabled)
              text: "✓"
              color: root.bg
              font.pixelSize: 9
              font.bold: true
            }
          }
          Text {
            textFormat: Text.PlainText
            id: nestedWpLab
            text: "Also cycle wallpapers"
            color: root.fg
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: if (svc) svc.setThemeCycle({
            wallpaperEnabled: !(root.config.themeCycle && root.config.themeCycle.wallpaperEnabled)
          })
        }
      }

      Row {
        visible: root.scheduleModeId() === "themes"
        spacing: Style.space(8)
        Text {
          textFormat: Text.PlainText
          anchors.verticalCenter: parent.verticalCenter
          width: 72
          text: "Wallpapers"
          color: root.muted
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
        TextField {
          width: 72
          color: root.fg
          font.family: root.fontFamily
          text: String((root.config.themeCycle && root.config.themeCycle.wallpaperMinutes) || 5)
          inputMethodHints: Qt.ImhDigitsOnly
          onEditingFinished: {
            if (!svc) return
            var n = parseInt(text, 10)
            if (isNaN(n)) n = 5
            svc.setThemeCycle({ wallpaperMinutes: n, resetStamp: true })
          }
          background: Rectangle {
            color: Util.alpha(root.fg, 0.08)
            radius: Style.cornerRadius
            border.width: 1
            border.color: Util.alpha(root.fg, 0.14)
          }
        }
        Text {
          textFormat: Text.PlainText
          anchors.verticalCenter: parent.verticalCenter
          text: "minutes"
          color: root.muted
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
      }
    }

    ColumnLayout {
      id: timedPane
      visible: !root.isCycleMode()
      anchors.fill: parent
      spacing: Style.space(12)

  Text {
    textFormat: Text.PlainText
    text: config.schedule.mode === "sun"
      ? "Sunrise and sunset use your weather location. Choose a target for each row. Select a folder to walk its themes until the period ends, or open a folder and pick one theme. Expand a row to set how often themes change and to rotate wallpapers."
      : "Choose a target for each time. Select a folder to walk its themes until the next time, or open a folder and pick one theme. ThemeBook applies the latest row whose time has already passed. Expand a row to set how often themes change and to rotate wallpapers."
    color: root.muted
    wrapMode: Text.WordWrap
    Layout.fillWidth: true
    font.family: root.fontFamily
    font.pixelSize: Style.font.caption
  }

  RowLayout {
    visible: config.schedule.mode === "rules" || config.schedule.mode === "sun"
    Layout.fillWidth: true
    Item { Layout.fillWidth: true }
    Rectangle {
      Layout.preferredWidth: expandAllLab.implicitWidth + Style.space(16)
      Layout.preferredHeight: Style.space(26)
      radius: Style.cornerRadius
      color: Util.alpha(root.fg, 0.08)
      Text {
        textFormat: Text.PlainText
        id: expandAllLab
        anchors.centerIn: parent
        text: root.scheduleAllExpanded() ? "Collapse all" : "Expand all"
        color: root.fg
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }
      MouseArea {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        onClicked: root.setScheduleExpandAll(!root.scheduleAllExpanded())
      }
    }
  }

  RowLayout {
    Layout.fillWidth: true
    Layout.leftMargin: Style.space(8)
    Layout.rightMargin: Style.space(8)
    spacing: Style.space(8)
    Text {
      textFormat: Text.PlainText
      Layout.preferredWidth: 96
      text: config.schedule.mode === "sun" ? "When" : "Time"
      color: root.muted
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }
    Text {
      textFormat: Text.PlainText
      visible: !!root.config.clock12
      Layout.preferredWidth: 52
      text: config.schedule.mode === "sun" ? "" : "AM/PM"
      color: root.muted
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }
    Text {
      textFormat: Text.PlainText
      Layout.fillWidth: true
      text: "Theme"
      color: root.muted
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }
    Text {
      textFormat: Text.PlainText
      Layout.preferredWidth: 64
      horizontalAlignment: Text.AlignHCenter
      text: config.schedule.mode === "sun" ? "" : "On"
      color: root.muted
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }
    Text {
      textFormat: Text.PlainText
      Layout.preferredWidth: 80
      horizontalAlignment: Text.AlignHCenter
      text: ""
      font.pixelSize: 1
    }
    Item { Layout.preferredWidth: Style.space(28) }
  }

  Flickable {
    Layout.fillWidth: true
    Layout.fillHeight: true
    clip: true
    contentWidth: width
    contentHeight: schedCol.height
    boundsBehavior: Flickable.StopAtBounds

    Column {
      id: schedCol
      width: parent.width
      spacing: Style.space(6)

      Repeater {
        model: config.schedule.mode === "sun" || root.isCycleMode() ? [] : root.scheduleViewIds
        delegate: Rectangle {
          required property var modelData
          required property int index
          readonly property var rule: root.scheduleRuleById(modelData)
          readonly property bool expanded: root.isScheduleExpanded(String(modelData))
          readonly property bool folderTarget: !!(rule && rule.folderId)
          visible: !!rule
          width: schedCol.width
          height: expanded ? (folderTarget ? Style.space(136) : Style.space(92)) : Style.space(44)
          radius: Style.cornerRadius
          color: Util.alpha(root.fg, 0.06)
          border.width: rule && rule.enabled ? 1 : 0
          border.color: root.accent
          Column {
            anchors.fill: parent
            anchors.leftMargin: Style.space(8)
            anchors.rightMargin: Style.space(8)
            spacing: 0
          RowLayout {
            width: parent.width
            height: Style.space(44)
            spacing: Style.space(8)
            TextField {
              Layout.preferredWidth: 96
              Layout.minimumWidth: 96
              color: root.fg
              font.family: root.fontFamily
              activeFocusOnTab: false
              selectByMouse: true
              text: root.timeDraftId === modelData ? root.timeDraft : Model.formatHourMinute(rule ? rule.time : "", root.config.clock12)
              placeholderText: root.config.clock12 ? "7:00" : "19:00"
              onActiveFocusChanged: {
                if (activeFocus && rule) {
                  root.timeDraftId = modelData
                  root.timeDraft = Model.formatHourMinute(rule.time, root.config.clock12)
                  if (root.scheduleEditTime)
                    Qt.callLater(function() { selectAll() })
                  else
                    Qt.callLater(function() { deselect(); cursorPosition = length })
                } else if (!activeFocus && root.scheduleEditTime && root.scheduleCursor === index) {
                  root.scheduleEditTime = false
                  root.focusMain()
                }
              }
              onTextChanged: if (root.timeDraftId === modelData) root.timeDraft = text
              onAccepted: root.commitTime(modelData, text)
              onEditingFinished: root.commitTime(modelData, text)
              background: Rectangle {
                color: Util.alpha(root.fg, 0.08)
                radius: Style.cornerRadius
                border.width: 1
                border.color: (activeFocus && root.scheduleEditTime) || root.isSchedFocus(index, "time")
                  ? root.accent
                  : Util.alpha(root.fg, 0.14)
              }
            }
            Rectangle {
              visible: !!root.config.clock12
              Layout.preferredWidth: 52
              Layout.minimumWidth: 52
              Layout.preferredHeight: Style.space(32)
              radius: Style.cornerRadius
              color: Util.alpha(root.fg, 0.08)
              border.width: 1
              border.color: root.isSchedFocus(index, "ampm") ? root.accent : Util.alpha(root.fg, 0.14)
              Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: rule && Model.hourIsPm(rule.time) ? "PM" : "AM"
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
                font.bold: true
              }
              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (rule) root.toggleRuleMeridiem(rule)
              }
            }
            Rectangle {
              Layout.fillWidth: true
              Layout.preferredHeight: Style.space(32)
              radius: Style.cornerRadius
              color: Util.alpha(root.fg, 0.08)
              border.width: 1
              border.color: root.isSchedFocus(index, "theme") ? root.accent : Util.alpha(root.fg, 0.14)
              Text {
                textFormat: Text.PlainText
                anchors.fill: parent
                anchors.leftMargin: Style.space(8)
                anchors.rightMargin: Style.space(22)
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
                text: root.scheduleTargetText(rule ? rule.theme : "", rule ? rule.folderId : "")
                color: root.fg
                font.family: root.fontFamily
              }
              Text {
                textFormat: Text.PlainText
                anchors.right: parent.right
                anchors.rightMargin: Style.space(8)
                anchors.verticalCenter: parent.verticalCenter
                text: "▾"
                color: root.muted
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }
              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.themePickRuleId = modelData
              }
            }
            Rectangle {
              Layout.preferredWidth: 64
              Layout.preferredHeight: Style.space(28)
              radius: Style.cornerRadius
              color: rule && rule.enabled ? Util.alpha(root.accent, 0.28) : Util.alpha(root.fg, 0.08)
              border.width: 1
              border.color: root.isSchedFocus(index, "on") ? root.accent : "transparent"
              Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: rule && rule.enabled ? "On" : "Off"
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }
              MouseArea {
                anchors.fill: parent
                onClicked: if (svc && rule) svc.updateScheduleRule(rule.id, rule.time, rule.theme, !rule.enabled)
              }
            }
            Rectangle {
              Layout.preferredWidth: 80
              Layout.preferredHeight: Style.space(28)
              radius: Style.cornerRadius
              color: Util.alpha(root.fg, 0.08)
              border.width: 1
              border.color: root.isSchedFocus(index, "remove") ? root.accent : "transparent"
              Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: "Remove"
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }
              MouseArea {
                anchors.fill: parent
                onClicked: {
                  if (svc) svc.removeScheduleRule(modelData)
                  var ids = []
                  for (var i = 0; i < root.scheduleViewIds.length; i++)
                    if (root.scheduleViewIds[i] !== modelData) ids.push(root.scheduleViewIds[i])
                  root.scheduleViewIds = ids
                }
              }
            }
            Rectangle {
              Layout.preferredWidth: Style.space(28)
              Layout.preferredHeight: Style.space(28)
              radius: Style.cornerRadius
              color: expanded ? Util.alpha(root.accent, 0.28) : Util.alpha(root.fg, 0.08)
              Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: expanded ? "▼" : "▶"
                color: (rule && rule.wallpaperEnabled) ? root.accent : root.muted
                font.family: root.fontFamily
                font.pixelSize: Style.font.title
                font.bold: true
              }
              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggleScheduleExpand(String(modelData))
              }
            }
          }
          Row {
            visible: expanded && folderTarget
            width: parent.width
            height: Style.space(44)
            spacing: Style.space(8)
            Text {
              textFormat: Text.PlainText
              anchors.verticalCenter: parent.verticalCenter
              text: "Cycle themes"
              color: root.muted
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
            TextField {
              width: 72
              anchors.verticalCenter: parent.verticalCenter
              color: root.fg
              font.family: root.fontFamily
              text: String((rule && rule.cycleMinutes) || 30)
              inputMethodHints: Qt.ImhDigitsOnly
              onEditingFinished: {
                if (!svc || !rule) return
                var minutes = parseInt(text, 10)
                if (isNaN(minutes)) minutes = 30
                svc.updateScheduleRule(rule.id, rule.time, rule.theme, rule.enabled, { cycleMinutes: minutes })
              }
              background: Rectangle {
                color: Util.alpha(root.fg, 0.08)
                radius: Style.cornerRadius
                border.width: 1
                border.color: Util.alpha(root.fg, 0.14)
              }
            }
            Text {
              textFormat: Text.PlainText
              anchors.verticalCenter: parent.verticalCenter
              text: "minutes"
              color: root.muted
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
          }
          Row {
            visible: expanded
            width: parent.width
            height: Style.space(44)
            spacing: Style.space(8)
            Text {
              textFormat: Text.PlainText
              anchors.verticalCenter: parent.verticalCenter
              text: "Wallpapers"
              color: root.muted
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
            Rectangle {
              width: wpOnLab.implicitWidth + Style.space(28)
              height: Style.space(28)
              anchors.verticalCenter: parent.verticalCenter
              radius: Style.cornerRadius
              color: rule && rule.wallpaperEnabled ? Util.alpha(root.accent, 0.32) : Util.alpha(root.fg, 0.08)
              border.width: 1
              border.color: rule && rule.wallpaperEnabled ? root.accent : Util.alpha(root.fg, 0.14)
              Row {
                anchors.centerIn: parent
                spacing: Style.space(6)
                Rectangle {
                  width: Style.space(12)
                  height: Style.space(12)
                  radius: Style.cornerRadius
                  color: rule && rule.wallpaperEnabled ? root.accent : root.bg
                  border.width: 1
                  border.color: root.fg
                  Text {
                    textFormat: Text.PlainText
                    anchors.centerIn: parent
                    visible: !!(rule && rule.wallpaperEnabled)
                    text: "✓"
                    color: root.bg
                    font.pixelSize: 9
                    font.bold: true
                  }
                }
                Text {
                  textFormat: Text.PlainText
                  id: wpOnLab
                  text: rule && rule.wallpaperEnabled ? "On" : "Off"
                  color: root.fg
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                }
              }
              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (svc && rule) svc.updateScheduleRule(rule.id, rule.time, rule.theme, rule.enabled, {
                  enabled: !(rule.wallpaperEnabled)
                })
              }
            }
            TextField {
              width: 72
              anchors.verticalCenter: parent.verticalCenter
              color: root.fg
              font.family: root.fontFamily
              text: String((rule && rule.wallpaperMinutes) || 5)
              inputMethodHints: Qt.ImhDigitsOnly
              onEditingFinished: {
                if (!svc || !rule) return
                var n = parseInt(text, 10)
                if (isNaN(n)) n = 5
                svc.updateScheduleRule(rule.id, rule.time, rule.theme, rule.enabled, { minutes: n })
              }
              background: Rectangle {
                color: Util.alpha(root.fg, 0.08)
                radius: Style.cornerRadius
                border.width: 1
                border.color: Util.alpha(root.fg, 0.14)
              }
            }
            Text {
              textFormat: Text.PlainText
              anchors.verticalCenter: parent.verticalCenter
              text: "minutes"
              color: root.muted
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
          }
          }
        }
      }

      Repeater {
        model: config.schedule.mode === "sun" ? [{ id: "day", label: "Sunrise" }, { id: "night", label: "Sunset" }] : []
        delegate: Rectangle {
          required property var modelData
          required property int index
          readonly property bool expanded: root.isScheduleExpanded("sun-" + modelData.id)
          readonly property bool wpOn: modelData.id === "day"
            ? !!(config.schedule.sun && config.schedule.sun.dayWallpaperEnabled)
            : !!(config.schedule.sun && config.schedule.sun.nightWallpaperEnabled)
          readonly property int wpMin: modelData.id === "day"
            ? ((config.schedule.sun && config.schedule.sun.dayWallpaperMinutes) || 5)
            : ((config.schedule.sun && config.schedule.sun.nightWallpaperMinutes) || 5)
          readonly property bool folderTarget: modelData.id === "day"
            ? !!(config.schedule.sun && config.schedule.sun.dayFolderId)
            : !!(config.schedule.sun && config.schedule.sun.nightFolderId)
          readonly property int cycleMin: modelData.id === "day"
            ? ((config.schedule.sun && config.schedule.sun.dayCycleMinutes) || 30)
            : ((config.schedule.sun && config.schedule.sun.nightCycleMinutes) || 30)
          width: schedCol.width
          height: expanded ? (folderTarget ? Style.space(136) : Style.space(92)) : Style.space(44)
          radius: Style.cornerRadius
          color: Util.alpha(root.fg, 0.06)
          border.width: root.scheduleCursor === index ? 1 : 0
          border.color: root.accent
          Column {
            anchors.fill: parent
            anchors.leftMargin: Style.space(8)
            anchors.rightMargin: Style.space(8)
            spacing: 0
          RowLayout {
            width: parent.width
            height: Style.space(44)
            spacing: Style.space(8)
            Text {
              textFormat: Text.PlainText
              Layout.preferredWidth: 96
              text: modelData.label
              color: root.fg
              font.family: root.fontFamily
            }
            Item {
              visible: !!root.config.clock12
              Layout.preferredWidth: 52
            }
            Rectangle {
              Layout.fillWidth: true
              Layout.preferredHeight: Style.space(32)
              radius: Style.cornerRadius
              color: Util.alpha(root.fg, 0.08)
              border.width: 1
              border.color: root.isSchedFocus(index, "theme") ? root.accent : Util.alpha(root.fg, 0.14)
              Text {
                textFormat: Text.PlainText
                anchors.fill: parent
                anchors.leftMargin: Style.space(8)
                anchors.rightMargin: Style.space(22)
                elide: Text.ElideRight
                verticalAlignment: Text.AlignVCenter
                text: root.scheduleTargetText(
                  modelData.id === "day" ? config.schedule.sun.day : config.schedule.sun.night,
                  modelData.id === "day" ? config.schedule.sun.dayFolderId : config.schedule.sun.nightFolderId
                )
                color: root.fg
                font.family: root.fontFamily
              }
              Text {
                textFormat: Text.PlainText
                anchors.right: parent.right
                anchors.rightMargin: Style.space(8)
                anchors.verticalCenter: parent.verticalCenter
                text: "▾"
                color: root.muted
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }
              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.themePickRuleId = "sun-" + modelData.id
              }
            }
            Item { Layout.preferredWidth: 64 }
            Item { Layout.preferredWidth: 80 }
            Rectangle {
              Layout.preferredWidth: Style.space(28)
              Layout.preferredHeight: Style.space(28)
              radius: Style.cornerRadius
              color: expanded ? Util.alpha(root.accent, 0.28) : Util.alpha(root.fg, 0.08)
              Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: expanded ? "▼" : "▶"
                color: wpOn ? root.accent : root.muted
                font.family: root.fontFamily
                font.pixelSize: Style.font.title
                font.bold: true
              }
              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.toggleScheduleExpand("sun-" + modelData.id)
              }
            }
          }
          Row {
            visible: expanded && folderTarget
            width: parent.width
            height: Style.space(44)
            spacing: Style.space(8)
            Text {
              textFormat: Text.PlainText
              anchors.verticalCenter: parent.verticalCenter
              text: "Cycle themes"
              color: root.muted
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
            TextField {
              width: 72
              anchors.verticalCenter: parent.verticalCenter
              color: root.fg
              font.family: root.fontFamily
              text: String(cycleMin)
              inputMethodHints: Qt.ImhDigitsOnly
              onEditingFinished: {
                if (!svc) return
                var minutes = parseInt(text, 10)
                if (isNaN(minutes)) minutes = 30
                if (modelData.id === "day") svc.setSchedule({ dayCycleMinutes: minutes })
                else svc.setSchedule({ nightCycleMinutes: minutes })
              }
              background: Rectangle {
                color: Util.alpha(root.fg, 0.08)
                radius: Style.cornerRadius
                border.width: 1
                border.color: Util.alpha(root.fg, 0.14)
              }
            }
            Text {
              textFormat: Text.PlainText
              anchors.verticalCenter: parent.verticalCenter
              text: "minutes"
              color: root.muted
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
          }
          Row {
            visible: expanded
            width: parent.width
            height: Style.space(44)
            spacing: Style.space(8)
            Text {
              textFormat: Text.PlainText
              anchors.verticalCenter: parent.verticalCenter
              text: "Wallpapers"
              color: root.muted
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
            Rectangle {
              width: Style.space(56)
              height: Style.space(28)
              anchors.verticalCenter: parent.verticalCenter
              radius: Style.cornerRadius
              color: wpOn ? Util.alpha(root.accent, 0.32) : Util.alpha(root.fg, 0.08)
              border.width: 1
              border.color: wpOn ? root.accent : Util.alpha(root.fg, 0.14)
              Text {
                textFormat: Text.PlainText
                anchors.centerIn: parent
                text: wpOn ? "On" : "Off"
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }
              MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: if (svc) {
                  if (modelData.id === "day") svc.setSchedule({ dayWallpaperEnabled: !wpOn })
                  else svc.setSchedule({ nightWallpaperEnabled: !wpOn })
                }
              }
            }
            TextField {
              width: 72
              anchors.verticalCenter: parent.verticalCenter
              color: root.fg
              font.family: root.fontFamily
              text: String(wpMin)
              inputMethodHints: Qt.ImhDigitsOnly
              onEditingFinished: {
                if (!svc) return
                var n = parseInt(text, 10)
                if (isNaN(n)) n = 5
                if (modelData.id === "day") svc.setSchedule({ dayWallpaperMinutes: n })
                else svc.setSchedule({ nightWallpaperMinutes: n })
              }
              background: Rectangle {
                color: Util.alpha(root.fg, 0.08)
                radius: Style.cornerRadius
                border.width: 1
                border.color: Util.alpha(root.fg, 0.14)
              }
            }
            Text {
              textFormat: Text.PlainText
              anchors.verticalCenter: parent.verticalCenter
              text: "minutes"
              color: root.muted
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
          }
          }
        }
      }

      Rectangle {
        visible: config.schedule.mode !== "sun" && !root.isCycleMode()
        width: addRuleLab.implicitWidth + Style.space(16)
        height: Style.space(30)
        radius: Style.cornerRadius
        color: Util.alpha(root.accent, 0.22)
        border.width: root.scheduleCursor === root.scheduleViewIds.length ? 1 : 0
        border.color: root.accent
        Text {
          textFormat: Text.PlainText
          id: addRuleLab
          anchors.centerIn: parent
          text: "Add time"
          color: root.fg
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
        MouseArea {
          anchors.fill: parent
          onClicked: {
            if (!svc) return
            var slug = selectedSlug || (root.themes[0] ? root.themes[0].slug : "")
            if (!slug) return
            var id = svc.addScheduleRule("07:00", slug)
            svc.setSchedule({ mode: "rules" })
            var ids = root.scheduleViewIds.slice()
            ids.push(id)
            root.scheduleViewIds = ids
          }
        }
      }
    }
  }
  }
}
}
