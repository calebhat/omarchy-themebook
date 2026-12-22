pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Commons
import qs.Ui
import "Model.js" as Model

Item {
  id: modals
  required property var panel
  readonly property var root: panel
  readonly property var svc: panel.svc
  anchors.fill: parent
  z: 36

  Rectangle {
    visible: root.addFolderId.length > 0
    anchors.fill: parent
    z: 36
    color: Util.alpha(root.bg, 0.72)
    onVisibleChanged: if (visible) Qt.callLater(function() { addSearchField.forceActiveFocus() })
    MouseArea { anchors.fill: parent; onClicked: root.closeAddModal() }
    Rectangle {
      width: 480
      height: 520
      radius: Style.cornerRadius
      color: root.bg
      border.color: root.accent
      border.width: 1
      anchors.centerIn: parent
      MouseArea { anchors.fill: parent; onClicked: { } }
      ColumnLayout {
        anchors.fill: parent
        anchors.margins: Style.space(16)
        spacing: Style.space(10)
        Text {
          textFormat: Text.PlainText
          text: "Add themes"
          color: root.fg
          font.family: root.fontFamily
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }
        Text {
          textFormat: Text.PlainText
          Layout.fillWidth: true
          wrapMode: Text.WordWrap
          text: "Check to add. Uncheck to remove. Themes in “" + root.addFolderName + "”."
          color: root.muted
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
        TextField {
          id: addSearchField
          Layout.fillWidth: true
          placeholderText: "Filter themes"
          text: root.addQuery
          onTextChanged: root.addQuery = text
          Keys.onEscapePressed: root.closeAddModal()
        }
        ListView {
          Layout.fillWidth: true
          Layout.fillHeight: true
          clip: true
          model: root.addThemeChoices
          spacing: Style.space(2)
          delegate: Rectangle {
            required property var modelData
            width: ListView.view.width
            height: Style.space(36)
            radius: Style.cornerRadius
            color: addThemeHover.containsMouse ? Util.alpha(root.accent, 0.12) : "transparent"
            RowLayout {
              anchors.fill: parent
              anchors.leftMargin: Style.space(8)
              anchors.rightMargin: Style.space(8)
              spacing: Style.space(8)
              Rectangle {
                Layout.preferredWidth: Style.space(16)
                Layout.preferredHeight: Style.space(16)
                radius: Style.cornerRadius
                color: modelData.checked ? root.accent : root.bg
                border.width: 1
                border.color: root.fg
                Text {
                  textFormat: Text.PlainText
                  anchors.centerIn: parent
                  visible: modelData.checked
                  text: "✓"
                  color: root.bg
                  font.pixelSize: 10
                  font.bold: true
                }
              }
              Text {
                textFormat: Text.PlainText
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: modelData.name
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
              }
              Text {
                textFormat: Text.PlainText
                text: modelData.source
                color: root.muted
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }
            }
            MouseArea {
              id: addThemeHover
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: root.toggleAddDraft(modelData.slug)
            }
          }
        }
        Row {
          spacing: Style.space(8)
          Rectangle {
            width: 80
            height: Style.space(30)
            radius: Style.cornerRadius
            color: Util.alpha(root.fg, 0.08)
            Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: "Cancel"; color: root.fg; font.family: root.fontFamily }
            MouseArea { anchors.fill: parent; onClicked: root.closeAddModal() }
          }
          Rectangle {
            width: addSaveLab.implicitWidth + Style.space(20)
            height: Style.space(30)
            radius: Style.cornerRadius
            color: Util.alpha(root.accent, 0.28)
            Text {
              textFormat: Text.PlainText
              id: addSaveLab
              anchors.centerIn: parent
              text: "Save folder"
              color: root.fg
              font.family: root.fontFamily
            }
            MouseArea { anchors.fill: parent; onClicked: root.saveAddModal() }
          }
        }
      }
    }
  }

  Rectangle {
    visible: root.assignSlug.length > 0
    anchors.fill: parent
    z: 36
    color: Util.alpha(root.bg, 0.72)
    MouseArea { anchors.fill: parent; onClicked: root.closeAssignModal() }
    Rectangle {
      width: 420
      height: 460
      radius: Style.cornerRadius
      color: root.bg
      border.color: root.accent
      border.width: 1
      anchors.centerIn: parent
      MouseArea { anchors.fill: parent; onClicked: { } }
      ColumnLayout {
        anchors.fill: parent
        anchors.margins: Style.space(16)
        spacing: Style.space(10)
        Text {
          textFormat: Text.PlainText
          text: "Move to folder"
          color: root.fg
          font.family: root.fontFamily
          font.pixelSize: Style.font.subtitle
          font.bold: true
        }
        Text {
          textFormat: Text.PlainText
          Layout.fillWidth: true
          wrapMode: Text.WordWrap
          text: "Check folders to add this theme. Uncheck to remove. A theme can be in more than one folder."
          color: root.muted
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
        ListView {
          Layout.fillWidth: true
          Layout.fillHeight: true
          clip: true
          model: root.assignFolderChoices
          spacing: Style.space(2)
          delegate: Rectangle {
            required property var modelData
            width: ListView.view.width
            height: Style.space(36)
            radius: Style.cornerRadius
            color: assignHover.containsMouse ? Util.alpha(root.accent, 0.12) : "transparent"
            RowLayout {
              anchors.fill: parent
              anchors.leftMargin: Style.space(8)
              anchors.rightMargin: Style.space(8)
              spacing: Style.space(8)
              Rectangle {
                Layout.preferredWidth: Style.space(16)
                Layout.preferredHeight: Style.space(16)
                radius: Style.cornerRadius
                color: modelData.checked ? root.accent : root.bg
                border.width: 1
                border.color: root.fg
                Text {
                  textFormat: Text.PlainText
                  anchors.centerIn: parent
                  visible: modelData.checked
                  text: "✓"
                  color: root.bg
                  font.pixelSize: 10
                  font.bold: true
                }
              }
              Text {
                textFormat: Text.PlainText
                Layout.fillWidth: true
                elide: Text.ElideRight
                text: modelData.name
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.bodySmall
              }
            }
            MouseArea {
              id: assignHover
              anchors.fill: parent
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: root.toggleAssignDraft(modelData.id)
            }
          }
        }
        Text {
          textFormat: Text.PlainText
          text: "+ New folder"
          color: root.accent
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              root.promptKind = "folder"
              root.promptText = ""
            }
          }
        }
        Row {
          spacing: Style.space(8)
          Rectangle {
            width: 80
            height: Style.space(30)
            radius: Style.cornerRadius
            color: Util.alpha(root.fg, 0.08)
            Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: "Cancel"; color: root.fg; font.family: root.fontFamily }
            MouseArea { anchors.fill: parent; onClicked: root.closeAssignModal() }
          }
          Rectangle {
            width: assignSaveLab.implicitWidth + Style.space(20)
            height: Style.space(30)
            radius: Style.cornerRadius
            color: Util.alpha(root.accent, 0.28)
            Text {
              textFormat: Text.PlainText
              id: assignSaveLab
              anchors.centerIn: parent
              text: "Save folders"
              color: root.fg
              font.family: root.fontFamily
            }
            MouseArea { anchors.fill: parent; onClicked: root.saveAssignModal() }
          }
        }
      }
    }
  }

  Rectangle {
    visible: root.promptKind.length > 0
    anchors.fill: parent
    z: 40
    color: Util.alpha(root.bg, 0.72)
    onVisibleChanged: if (visible) { promptField.text = root.promptText; Qt.callLater(function() { promptField.forceActiveFocus() }) }
    MouseArea { anchors.fill: parent; onClicked: root.cancelPrompt() }

    Rectangle {
      width: 380
      height: 168
      radius: Style.cornerRadius
      color: root.bg
      border.color: root.accent
      border.width: 1
      anchors.centerIn: parent
      MouseArea { anchors.fill: parent; onClicked: { /* keep dialog open */ } }

      Column {
        anchors.centerIn: parent
        spacing: Style.space(10)
        Text {
          textFormat: Text.PlainText
          text: root.promptKind === "rename" ? "Rename folder" : root.promptKind === "theme" ? "Rename theme" : "New folder"
          color: root.fg
          font.family: root.fontFamily
          font.pixelSize: Style.font.subtitle
        }
        TextField {
          id: promptField
          width: 320
          text: root.promptText
          onTextChanged: root.promptText = text
          onAccepted: root.submitPrompt()
          Keys.onEscapePressed: root.cancelPrompt()
        }
        Row {
          spacing: Style.space(8)
          Rectangle {
            width: cancelLabel.implicitWidth + Style.space(16)
            height: Style.space(30)
            radius: Style.cornerRadius
            color: Util.alpha(root.fg, 0.08)
            Text {
              textFormat: Text.PlainText
              id: cancelLabel
              anchors.centerIn: parent
              text: "Cancel"
              color: root.fg
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
            MouseArea { anchors.fill: parent; onClicked: root.cancelPrompt() }
          }
          Rectangle {
            width: okLabel.implicitWidth + Style.space(16)
            height: Style.space(30)
            radius: Style.cornerRadius
            color: Util.alpha(root.accent, 0.28)
            Text {
              textFormat: Text.PlainText
              id: okLabel
              anchors.centerIn: parent
              text: root.promptKind === "rename" || root.promptKind === "theme" ? "Rename" : "Create"
              color: root.fg
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
            MouseArea { anchors.fill: parent; onClicked: root.submitPrompt() }
          }
        }
      }
    }
  }

  Rectangle {
    visible: !!(svc && svc.pendingManualSlug)
    anchors.fill: parent
    z: 34
    color: Util.alpha(root.bg, 0.72)
    MouseArea { anchors.fill: parent; onClicked: if (svc) svc.cancelManualApply() }
    Rectangle {
      width: 440
      height: 180
      radius: Style.cornerRadius
      color: root.bg
      border.color: root.accent
      border.width: 1
      anchors.centerIn: parent
      MouseArea { anchors.fill: parent; onClicked: { } }
      Column {
        anchors.centerIn: parent
        spacing: Style.space(12)
        width: 400
        Text {
          textFormat: Text.PlainText
          width: parent.width
          wrapMode: Text.WordWrap
          text: {
            var name = (Model.themeBySlug(root.themes, svc ? svc.pendingManualSlug : "") || { name: "this theme" }).name
            return "Apply “" + name + "”? " + root.scheduleModeLabel() + " is on and will be turned off."
          }
          color: root.fg
          font.family: root.fontFamily
        }
        Row {
          spacing: Style.space(8)
          Rectangle {
            width: 80
            height: Style.space(30)
            radius: Style.cornerRadius
            color: Util.alpha(root.fg, 0.08)
            Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: "Cancel"; color: root.fg; font.family: root.fontFamily }
            MouseArea { anchors.fill: parent; onClicked: if (svc) svc.cancelManualApply() }
          }
          Rectangle {
            width: applyStopLab.implicitWidth + Style.space(20)
            height: Style.space(32)
            radius: Style.cornerRadius
            color: Util.alpha(root.accent, 0.28)
            Text {
              textFormat: Text.PlainText
              id: applyStopLab
              anchors.centerIn: parent
              text: "Apply and stop schedule"
              color: root.fg
              font.family: root.fontFamily
            }
            MouseArea { anchors.fill: parent; onClicked: if (svc) svc.confirmManualApply() }
          }
        }
      }
    }
  }

  Rectangle {
    visible: !!(svc && svc.updateOpen)
    anchors.fill: parent
    z: 38
    color: Util.alpha(root.bg, 0.72)
    MouseArea {
      anchors.fill: parent
      onClicked: if (svc && !svc.updateRunning) svc.closeGitUpdate()
    }

    Rectangle {
      width: 480
      height: 360
      radius: Style.cornerRadius
      color: root.bg
      border.color: root.accent
      border.width: 1
      anchors.centerIn: parent
      MouseArea { anchors.fill: parent; onClicked: { } }

      ColumnLayout {
        anchors.fill: parent
        anchors.margins: Style.space(16)
        spacing: Style.space(10)

        Text {
          textFormat: Text.PlainText
          text: (svc && svc.updateRunning) ? "Checking git themes" : "Git themes"
          color: root.fg
          font.family: root.fontFamily
          font.pixelSize: Style.font.title
          font.bold: true
        }

        Text {
          textFormat: Text.PlainText
          Layout.fillWidth: true
          wrapMode: Text.WordWrap
          text: {
            if (!svc) return ""
            if (svc.updateRunning && svc.updateTotal > 0)
              return "Checking " + svc.updateRows.length + " of " + svc.updateTotal + "…"
            if (svc.updateRunning) return "Finding git-installed themes…"
            return Model.gitUpdateSummary(svc.updateRows)
          }
          color: root.muted
          font.family: root.fontFamily
          font.pixelSize: Style.font.bodySmall
        }

        ListView {
          Layout.fillWidth: true
          Layout.fillHeight: true
          clip: true
          spacing: Style.space(6)
          model: svc ? svc.updateRows : []
          delegate: Column {
            required property var modelData
            width: ListView.view.width
            spacing: 2
            Text {
              textFormat: Text.PlainText
              width: parent.width
              elide: Text.ElideRight
              text: {
                var st = modelData.status
                var mark = st === "available" ? "available" : (st === "current" ? "current" : (st === "failed" ? "failed" : "checking"))
                return (modelData.name || modelData.slug) + " — " + mark
              }
              color: modelData.status === "failed" ? root.accent : root.fg
              font.family: root.fontFamily
              font.pixelSize: Style.font.bodySmall
            }
            Text {
              textFormat: Text.PlainText
              visible: !!(modelData.detail)
              width: parent.width
              wrapMode: Text.WordWrap
              text: modelData.detail || ""
              color: root.muted
              font.family: root.fontFamily
              font.pixelSize: Style.font.caption
            }
          }
        }

        Text {
          textFormat: Text.PlainText
          visible: !!(svc && !svc.updateRunning)
          Layout.fillWidth: true
          wrapMode: Text.WordWrap
          text: "Compares local HEAD to origin on user clones (not stock, not a symlink). Never merges or checks out remote theme content."
          color: root.muted
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }

        Row {
          spacing: Style.space(8)
          Rectangle {
            visible: !!(svc && svc.updateRunning)
            width: cancelUpLab.implicitWidth + Style.space(16)
            height: Style.space(30)
            radius: Style.cornerRadius
            color: Util.alpha(root.fg, 0.08)
            Text {
              textFormat: Text.PlainText
              id: cancelUpLab
              anchors.centerIn: parent
              text: "Cancel"
              color: root.fg
              font.family: root.fontFamily
            }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: if (svc) svc.cancelGitUpdate()
            }
          }
          Rectangle {
            visible: !!(svc && !svc.updateRunning)
            width: closeUpLab.implicitWidth + Style.space(16)
            height: Style.space(30)
            radius: Style.cornerRadius
            color: Util.alpha(root.accent, 0.28)
            Text {
              textFormat: Text.PlainText
              id: closeUpLab
              anchors.centerIn: parent
              text: "Close"
              color: root.fg
              font.family: root.fontFamily
            }
            MouseArea {
              anchors.fill: parent
              cursorShape: Qt.PointingHandCursor
              onClicked: if (svc) svc.closeGitUpdate()
            }
          }
        }
      }
    }
  }

  Rectangle {
    visible: root.confirmBg
    anchors.fill: parent
    z: 32
    color: Util.alpha(root.bg, 0.72)
    MouseArea { anchors.fill: parent; onClicked: root.confirmBg = false }
    Rectangle {
      width: 440
      height: 200
      radius: Style.cornerRadius
      color: root.bg
      border.color: root.accent
      border.width: 1
      anchors.centerIn: parent
      MouseArea { anchors.fill: parent; onClicked: { } }
      Column {
        anchors.centerIn: parent
        spacing: Style.space(12)
        width: 400
        Text {
          textFormat: Text.PlainText
          width: parent.width
          wrapMode: Text.WordWrap
          text: "Delete this background from the theme? The file is removed from disk. Packaged stock wallpapers cannot be deleted."
          color: root.fg
          font.family: root.fontFamily
        }
        Row {
          spacing: Style.space(8)
          Rectangle {
            width: 80
            height: Style.space(30)
            radius: Style.cornerRadius
            color: Util.alpha(root.fg, 0.08)
            Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: "Cancel"; color: root.fg; font.family: root.fontFamily }
            MouseArea { anchors.fill: parent; onClicked: root.confirmBg = false }
          }
          Rectangle {
            width: 150
            height: Style.space(30)
            radius: Style.cornerRadius
            color: Util.alpha(root.accent, 0.28)
            Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: "Delete background"; color: root.fg; font.family: root.fontFamily }
            MouseArea {
              anchors.fill: parent
              onClicked: {
                if (svc && root.selectedSlug && root.confirmBgPath) svc.deleteBackground(root.selectedSlug, root.confirmBgPath)
                root.confirmBg = false
              }
            }
          }
        }
      }
    }
  }

  Rectangle {
    visible: root.bgDestMode.length > 0
    anchors.fill: parent
    z: 33
    color: Util.alpha(root.bg, 0.72)
    onVisibleChanged: if (visible) Qt.callLater(function() { bgDestSearch.forceActiveFocus() })
    MouseArea { anchors.fill: parent; onClicked: root.closeBgDest() }
    Rectangle {
      width: 440
      height: 520
      radius: Style.cornerRadius
      color: root.bg
      border.color: root.accent
      border.width: 1
      anchors.centerIn: parent
      MouseArea { anchors.fill: parent; onClicked: { } }
      Column {
        anchors.fill: parent
        anchors.margins: Style.space(16)
        spacing: Style.space(8)
        Text {
          id: bgDestTitle
          textFormat: Text.PlainText
          text: root.bgDestMode === "move" ? "Move background to" : "Copy background to"
          color: root.fg
          font.family: root.fontFamily
          font.pixelSize: Style.font.subtitle
        }
        TextField {
          id: bgDestSearch
          width: parent.width
          color: root.fg
          font.family: root.fontFamily
          placeholderText: "Search themes"
          text: root.bgDestQuery
          onTextChanged: root.bgDestQuery = text
          Keys.onEscapePressed: function(event) {
            if (root.bgDestQuery.length) root.bgDestQuery = ""
            else root.closeBgDest()
            event.accepted = true
          }
          background: Rectangle {
            color: Util.alpha(root.fg, 0.08)
            radius: Style.cornerRadius
            border.width: 1
            border.color: Util.alpha(root.fg, 0.14)
          }
        }
        ListView {
          width: parent.width
          height: parent.height - bgDestTitle.height - bgDestSearch.height - bgDestCancel.height - parent.spacing * 3
          clip: true
          spacing: Style.space(4)
          model: root.destinationRows
          delegate: Item {
            required property var modelData
            width: ListView.view.width
            height: Style.space(32)
            Rectangle {
              anchors.fill: parent
              visible: modelData.rowType === "header"
              radius: Style.cornerRadius
              color: destHeadHover.containsMouse ? Util.alpha(root.fg, 0.08) : "transparent"
              Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: Style.space(8)
                anchors.right: parent.right
                elide: Text.ElideRight
                text: (modelData.collapsed ? "▸ " : "▾ ") + (modelData.title || "") + " (" + String(modelData.themeCount != null ? modelData.themeCount : 0) + ")"
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
                font.bold: true
              }
              MouseArea {
                id: destHeadHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: if (svc && modelData.id) svc.toggleCollapsed(modelData.id)
              }
            }
            Rectangle {
              anchors.fill: parent
              visible: modelData.rowType === "theme"
              radius: Style.cornerRadius
              color: destRowHover.containsMouse ? Util.alpha(root.accent, 0.2) : Util.alpha(root.fg, 0.06)
              Text {
                textFormat: Text.PlainText
                anchors.verticalCenter: parent.verticalCenter
                anchors.left: parent.left
                anchors.leftMargin: Style.space(22)
                anchors.right: parent.right
                anchors.rightMargin: Style.space(8)
                elide: Text.ElideRight
                text: modelData.rowType === "theme" ? (modelData.name || modelData.slug || "") : ""
                color: root.fg
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }
              MouseArea {
                id: destRowHover
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: {
                  if (!svc || !root.bgDestPath || !root.selectedSlug || !modelData.slug) return
                  if (root.bgDestMode === "move") svc.moveBackground(root.selectedSlug, root.bgDestPath, modelData.slug)
                  else svc.copyBackground(root.selectedSlug, root.bgDestPath, modelData.slug)
                  root.closeBgDest()
                }
              }
            }
          }
        }
        Rectangle {
          id: bgDestCancel
          width: 80
          height: Style.space(30)
          radius: Style.cornerRadius
          color: Util.alpha(root.fg, 0.08)
          Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: "Cancel"; color: root.fg; font.family: root.fontFamily }
          MouseArea { anchors.fill: parent; onClicked: root.closeBgDest() }
        }
      }
    }
  }

  Rectangle {
    visible: root.confirmRemove
    anchors.fill: parent
    z: 30
    color: Util.alpha(root.bg, 0.72)
    MouseArea { anchors.fill: parent; onClicked: root.confirmRemove = false }

    Rectangle {
      width: 440
      height: 220
      radius: Style.cornerRadius
      color: root.bg
      border.color: root.accent
      border.width: 1
      anchors.centerIn: parent
      MouseArea { anchors.fill: parent; onClicked: { } }

      Column {
        anchors.centerIn: parent
        spacing: Style.space(12)
        width: 400
        Text {
          textFormat: Text.PlainText
          width: parent.width
          wrapMode: Text.WordWrap
          text: root.selected
            ? ("Delete “" + root.selected.name + "” from this computer? This removes your theme folder and extra wallpapers. Packaged stock themes are not deleted. This cannot be undone.")
            : "Delete this user theme from disk? This cannot be undone."
          color: root.fg
          font.family: root.fontFamily
        }
        Row {
          spacing: Style.space(8)
          Rectangle {
            width: 80
            height: Style.space(30)
            radius: Style.cornerRadius
            color: Util.alpha(root.fg, 0.08)
            Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: "Cancel"; color: root.fg; font.family: root.fontFamily }
            MouseArea { anchors.fill: parent; onClicked: root.confirmRemove = false }
          }
          Rectangle {
            width: 120
            height: Style.space(30)
            radius: Style.cornerRadius
            color: Util.alpha(root.accent, 0.28)
            Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: "Delete from OS"; color: root.fg; font.family: root.fontFamily }
            MouseArea {
              anchors.fill: parent
              onClicked: {
                if (svc && selectedSlug) svc.removeTheme(selectedSlug)
                root.confirmRemove = false
              }
            }
          }
        }
      }
    }
  }

  Rectangle {
    visible: root.confirmFolderId.length > 0
    anchors.fill: parent
    z: 31
    color: Util.alpha(root.bg, 0.72)
    MouseArea { anchors.fill: parent; onClicked: root.confirmFolderId = "" }
    Rectangle {
      width: 420
      height: 150
      radius: Style.cornerRadius
      color: root.bg
      border.color: root.accent
      border.width: 1
      anchors.centerIn: parent
      Column {
        anchors.centerIn: parent
        spacing: Style.space(12)
        width: 380
        Text {
          textFormat: Text.PlainText
          width: parent.width
          wrapMode: Text.WordWrap
          text: "Delete folder “" + root.confirmFolderName + "”? Themes stay installed; they just leave this folder."
          color: root.fg
          font.family: root.fontFamily
        }
        Row {
          spacing: Style.space(8)
          Rectangle {
            width: 80
            height: Style.space(30)
            radius: Style.cornerRadius
            color: Util.alpha(root.fg, 0.08)
            Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: "Cancel"; color: root.fg; font.family: root.fontFamily }
            MouseArea { anchors.fill: parent; onClicked: root.confirmFolderId = "" }
          }
          Rectangle {
            width: 90
            height: Style.space(30)
            radius: Style.cornerRadius
            color: Util.alpha(root.accent, 0.28)
            Text { textFormat: Text.PlainText; anchors.centerIn: parent; text: "Delete"; color: root.fg; font.family: root.fontFamily }
            MouseArea {
              anchors.fill: parent
              onClicked: {
                if (svc) svc.deleteFolder(root.confirmFolderId)
                root.confirmFolderId = ""
              }
            }
          }
        }
      }
    }
  }

  Rectangle {
    visible: root.cycleFolderPickOpen
    anchors.fill: parent
    z: 33
    color: Util.alpha(root.bg, 0.72)
    MouseArea { anchors.fill: parent; onClicked: root.cycleFolderPickOpen = false }
    Rectangle {
      width: 380
      height: 360
      radius: Style.cornerRadius
      color: root.bg
      border.color: root.accent
      border.width: 1
      anchors.centerIn: parent
      MouseArea { anchors.fill: parent; onClicked: { } }
      Column {
        anchors.fill: parent
        anchors.margins: Style.space(14)
        spacing: Style.space(8)
        Text {
          textFormat: Text.PlainText
          text: "Folder"
          color: root.fg
          font.family: root.fontFamily
          font.pixelSize: Style.font.subtitle
        }
        ListView {
          width: parent.width
          height: parent.height - Style.space(36)
          clip: true
          model: Model.cycleFolderChoices(root.config)
          delegate: Rectangle {
            required property var modelData
            width: ListView.view.width
            height: Style.space(36)
            radius: Style.cornerRadius
            color: cycleFolderMouse.containsMouse ? Util.alpha(root.accent, 0.16) : "transparent"
            Text {
              textFormat: Text.PlainText
              anchors.verticalCenter: parent.verticalCenter
              anchors.left: parent.left
              anchors.leftMargin: Style.space(8)
              text: modelData.name || modelData.id
              color: root.fg
              font.family: root.fontFamily
            }
            MouseArea {
              id: cycleFolderMouse
              anchors.fill: parent
              hoverEnabled: true
              onClicked: {
                if (svc) {
                  if (root.scheduleModeId() === "themes")
                    svc.setThemeCycle({ folderId: modelData.id, resetStamp: true })
                  else
                    svc.setWallpaperCycle({ folderId: modelData.id, resetStamp: true })
                }
                root.cycleFolderPickOpen = false
              }
            }
          }
        }
      }
    }
  }

  Rectangle {
    visible: root.themePickRuleId.length > 0
    anchors.fill: parent
    z: 32
    color: Util.alpha(root.bg, 0.72)
    MouseArea { anchors.fill: parent; onClicked: root.themePickRuleId = "" }
    Rectangle {
      width: 420
      height: 420
      radius: Style.cornerRadius
      color: root.bg
      border.color: root.accent
      border.width: 1
      anchors.centerIn: parent
      MouseArea { anchors.fill: parent; onClicked: { } }
      Column {
        anchors.fill: parent
        anchors.margins: Style.space(14)
        spacing: Style.space(8)
        Text {
          textFormat: Text.PlainText
          text: "Choose target"
          color: root.fg
          font.family: root.fontFamily
          font.pixelSize: Style.font.subtitle
        }
        Text {
          textFormat: Text.PlainText
          width: parent.width
          wrapMode: Text.WordWrap
          text: "Select a folder, or open it and pick one theme."
          color: root.muted
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
        TextField {
          id: themePickSearch
          width: parent.width
          color: root.fg
          font.family: root.fontFamily
          placeholderText: "Fuzzy search"
          text: root.themePickQuery
          onTextChanged: root.themePickQuery = text
          Keys.onEscapePressed: root.themePickRuleId = ""
          background: Rectangle {
            color: Util.alpha(root.fg, 0.08)
            radius: Style.cornerRadius
            border.width: 1
            border.color: Util.alpha(root.fg, 0.14)
          }
        }
        ListView {
          width: parent.width
          height: parent.height - Style.space(108)
          clip: true
          model: root.schedulePickRows()
          delegate: Rectangle {
            required property var modelData
            width: ListView.view.width
            height: Style.space(36)
            color: themePickMouse.containsMouse ? Util.alpha(root.accent, 0.16) : "transparent"
            radius: Style.cornerRadius
            Item {
              anchors.fill: parent
              Item {
                id: pickChevron
                anchors.left: parent.left
                width: modelData.kind === "theme" ? Style.space(36) : (modelData.kind === "folder" ? Style.space(28) : 0)
                height: parent.height
                Text {
                  textFormat: Text.PlainText
                  visible: modelData.kind === "folder"
                  anchors.centerIn: parent
                  text: modelData.expanded ? "▼" : "▶"
                  color: root.muted
                  font.family: root.fontFamily
                  font.pixelSize: Style.font.caption
                }
                MouseArea {
                  anchors.fill: parent
                  enabled: modelData.kind === "folder"
                  cursorShape: modelData.kind === "folder" ? Qt.PointingHandCursor : Qt.ArrowCursor
                  onClicked: root.toggleSchedulePickFolder(modelData.id)
                }
              }
              Text {
                id: pickSelect
                textFormat: Text.PlainText
                visible: modelData.kind === "folder"
                anchors.right: parent.right
                anchors.rightMargin: Style.space(8)
                anchors.verticalCenter: parent.verticalCenter
                text: "Select"
                color: root.accent
                font.family: root.fontFamily
                font.pixelSize: Style.font.caption
              }
              Text {
                textFormat: Text.PlainText
                anchors.left: pickChevron.right
                anchors.right: modelData.kind === "folder" ? pickSelect.left : parent.right
                anchors.rightMargin: Style.space(8)
                anchors.verticalCenter: parent.verticalCenter
                elide: Text.ElideRight
                text: modelData.kind === "folder"
                  ? (modelData.name + " (" + modelData.count + ")")
                  : (modelData.name || modelData.slug)
                color: root.fg
                font.family: root.fontFamily
              }
            }
            MouseArea {
              id: themePickMouse
              anchors.fill: parent
              anchors.leftMargin: modelData.kind === "folder" ? Style.space(28) : 0
              hoverEnabled: true
              cursorShape: Qt.PointingHandCursor
              onClicked: root.applySchedulePick(modelData.kind, modelData.slug, modelData.id)
            }
          }
        }
      }
    }
    onVisibleChanged: if (visible) Qt.callLater(function() { themePickSearch.forceActiveFocus() })
  }
}
