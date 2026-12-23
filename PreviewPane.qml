pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import qs.Commons
import qs.Ui
import "Model.js" as Model

Rectangle {
  id: pane
  required property var panel
  readonly property var root: panel
  readonly property var svc: panel.svc

  Layout.fillWidth: true
  Layout.fillHeight: true
  radius: Style.cornerRadius
  color: Util.alpha(root.fg, 0.04)
  border.width: 1
  border.color: Util.alpha(root.fg, 0.1)

  ColumnLayout {
    anchors.fill: parent
    anchors.margins: Style.space(12)
    spacing: Style.space(8)

    Rectangle {
      id: heroBox
      Layout.fillWidth: true
      Layout.fillHeight: true
      Layout.minimumHeight: Style.space(220)
      radius: Style.cornerRadius
      clip: true
      color: Util.alpha(root.fg, 0.06)

      readonly property string currentPreview: root.previewPath()
      readonly property string currentLoopVideo: root.liveVideoPath(currentPreview)
      readonly property string currentIntroVideo: root.introVideoPath(currentPreview)
      readonly property bool playingIntro: root.previewPlayingIntro && currentIntroVideo.length > 0
      readonly property string currentVideo: playingIntro ? currentIntroVideo : currentLoopVideo
      readonly property bool currentIsVideo: currentVideo.length > 0
      readonly property bool currentIsGif: !currentIsVideo && root.isAnimatedImage(currentPreview)
      readonly property bool previewActive: root.opened && root.mainView === "browse"
      readonly property bool reducedMotion: Style.duration(1) === 0
      readonly property bool wantsPlay: playingIntro || (reducedMotion ? root.previewUserForcePlay : !root.previewUserPaused)
      readonly property bool canPlayLoop: currentLoopVideo.length > 0 || root.isAnimatedImage(currentPreview)
      readonly property bool hasIntro: currentIntroVideo.length > 0

      onCurrentPreviewChanged: Qt.callLater(bgStrip.revealPreview)

      Image {
        id: hero
        anchors.fill: parent
        visible: !heroBox.currentIsVideo && !heroBox.currentIsGif
        source: (!heroBox.currentPreview || heroBox.currentIsVideo || heroBox.currentIsGif)
          ? ""
          : Util.fileUrl(heroBox.currentPreview)
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        cache: true
        sourceSize.width: 1920
        sourceSize.height: 1080
      }
      AnimatedImage {
        id: heroGif
        anchors.fill: parent
        visible: heroBox.currentIsGif
        source: heroBox.currentIsGif ? Util.fileUrl(heroBox.currentPreview) : ""
        playing: heroBox.currentIsGif && heroBox.previewActive && heroBox.wantsPlay
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        cache: false
      }
      Image {
        id: heroPoster
        anchors.fill: parent
        visible: heroBox.currentIsVideo
        source: {
          if (!heroBox.currentIsVideo) return ""
          var poster = root.livePoster(heroBox.currentPreview)
          return poster ? Util.fileUrl(poster) : ""
        }
        fillMode: Image.PreserveAspectFit
        asynchronous: true
        cache: true
        sourceSize.width: 1920
        sourceSize.height: 1080
      }
      Loader {
        id: liveLoader
        anchors.fill: parent
        active: heroBox.previewActive && heroBox.currentIsVideo && (!heroBox.reducedMotion || heroBox.wantsPlay)
        source: "LivePreview.qml"
      }
      Binding {
        target: liveLoader.item
        property: "fileUrl"
        when: liveLoader.status === Loader.Ready && liveLoader.item
        value: heroBox.currentIsVideo ? Util.fileUrl(heroBox.currentVideo) : ""
      }
      Binding {
        target: liveLoader.item
        property: "playing"
        when: liveLoader.status === Loader.Ready && liveLoader.item
        value: heroBox.previewActive && heroBox.wantsPlay
      }
      Binding {
        target: liveLoader.item
        property: "looping"
        when: liveLoader.status === Loader.Ready && liveLoader.item
        value: !heroBox.playingIntro
      }
      Connections {
        target: liveLoader.item
        function onFinished() {
          root.previewPlayingIntro = false
        }
      }
      MouseArea {
        anchors.fill: parent
        enabled: heroBox.canPlayLoop || heroBox.playingIntro
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: root.togglePreviewPlayback()
      }
      Row {
        z: 3
        visible: heroBox.canPlayLoop || heroBox.hasIntro
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: Style.space(8)
        spacing: Style.space(6)
        Rectangle {
          visible: heroBox.canPlayLoop || heroBox.playingIntro
          height: Style.space(24)
          width: playBtnLab.implicitWidth + Style.space(14)
          radius: Style.cornerRadius
          color: Util.alpha(root.bg, 0.76)
          border.width: 1
          border.color: Util.alpha(root.fg, 0.18)
          Text {
            id: playBtnLab
            textFormat: Text.PlainText
            anchors.centerIn: parent
            text: heroBox.wantsPlay ? "Pause" : "Play"
            color: root.fg
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.togglePreviewPlayback()
          }
        }
        Rectangle {
          visible: heroBox.hasIntro
          height: Style.space(24)
          width: introBtnLab.implicitWidth + Style.space(14)
          radius: Style.cornerRadius
          color: heroBox.playingIntro ? Util.alpha(root.accent, 0.78) : Util.alpha(root.bg, 0.76)
          border.width: 1
          border.color: heroBox.playingIntro ? root.accent : Util.alpha(root.fg, 0.18)
          Text {
            id: introBtnLab
            textFormat: Text.PlainText
            anchors.centerIn: parent
            text: heroBox.playingIntro ? "Stop intro" : "Play intro"
            color: root.fg
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: root.togglePreviewIntro()
          }
        }
      }
      Text {
        textFormat: Text.PlainText
        visible: {
          if (!root.selected) return true
          if (!heroBox.currentPreview) return true
          if (heroBox.currentIsVideo) {
            var videoFailed = liveLoader.status === Loader.Error || !!(liveLoader.item && liveLoader.item.failed)
            return videoFailed && heroPoster.status === Image.Error
          }
          if (heroBox.currentIsGif) return heroGif.status === AnimatedImage.Error
          return hero.status === Image.Error
        }
        anchors.centerIn: parent
        text: !root.selected ? "Select a theme" : "No preview"
        color: root.muted
        font.family: root.fontFamily
      }
    }

    Text {
      textFormat: Text.PlainText
      text: root.selected ? root.selected.name : ""
      color: root.fg
      font.family: root.fontFamily
      font.pixelSize: Style.font.title
      font.bold: true
    }

    Text {
      textFormat: Text.PlainText
      visible: !!root.selected
      text: {
        if (!root.selected) return ""
        var bits = [root.selected.source === "user" ? "User" : "Stock"]
        if (root.selected.mode) bits.push(root.selected.mode)
        if (root.selected.git) bits.push("git")
        if (root.selected.current) bits.push("current")
        var addedLabel = Model.formatAddedAgo(root.selected.added)
        if (addedLabel) bits.push(root.strings.t("preview.added").arg(addedLabel))
        return bits.join(" · ")
      }
      color: root.muted
      font.family: root.fontFamily
      font.pixelSize: Style.font.bodySmall
    }

    RowLayout {
      Layout.fillWidth: true
      spacing: Style.space(8)
      visible: !!root.selected

      Row {
        spacing: Style.space(5)
        Repeater {
          model: root.selected ? Model.colorKeys() : []
          delegate: Rectangle {
            required property var modelData
            readonly property string hex: {
              var raw = root.selected && root.selected.colors ? root.selected.colors[modelData] : ""
              return Model.normalizeHex(raw)
            }
            width: Style.space(16)
            height: Style.space(16)
            radius: Style.cornerRadius
            color: Model.colorFor(hex)
            border.width: 1
            border.color: Util.alpha(root.fg, 0.25)
            Accessible.role: Accessible.Button
            Accessible.name: hex ? ("Copy " + modelData + " " + hex) : modelData
            MouseArea {
              anchors.fill: parent
              enabled: hex !== ""
              hoverEnabled: true
              cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
              onEntered: root.hoverColorKey = modelData
              onExited: if (root.hoverColorKey === modelData) root.hoverColorKey = ""
              onClicked: if (hex) root.copyToClipboard(hex, "Copied " + hex)
            }
          }
        }
      }

      Text {
        textFormat: Text.PlainText
        Layout.fillWidth: true
        elide: Text.ElideRight
        text: root.copyNotice || root.hoverColorHint()
        color: root.copyNotice ? root.accent : root.muted
        font.family: root.fontFamily
        font.pixelSize: Style.font.caption
      }

      Rectangle {
        visible: !!(root.selected && Model.paletteText(root.selected.colors))
        width: paletteBtnLabel.implicitWidth + Style.space(16)
        height: Style.space(30)
        radius: Style.cornerRadius
        color: Util.alpha(root.fg, 0.08)
        Text {
          textFormat: Text.PlainText
          id: paletteBtnLabel
          anchors.centerIn: parent
          text: "Copy palette"
          color: root.fg
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: root.copySelectedPalette()
        }
      }
    }

    Text {
      textFormat: Text.PlainText
      visible: root.backgroundStrip().length > 0
      text: "Backgrounds — click to preview here. Apps returns to the theme preview. Star a wallpaper as default for apply and picker."
      color: root.muted
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }

    ListView {
      id: bgStrip
      Layout.fillWidth: true
      Layout.preferredHeight: 96
      orientation: ListView.Horizontal
      clip: true
      spacing: Style.space(6)
      visible: root.backgroundStrip().length > 0
      model: root.backgroundStrip()
      function revealPreview() {
        var cur = root.previewPath()
        var list = model || []
        for (var i = 0; i < list.length; i++) {
          if (list[i] === cur) {
            positionViewAtIndex(i, ListView.Contain)
            return
          }
        }
      }
      delegate: Rectangle {
        required property var modelData
        readonly property bool isAppPreview: root.stripIsAppPreview(modelData)
        readonly property bool isDefault: !isAppPreview && !!(root.selected && Model.defaultWallpaper(root.config, root.selected) === modelData)
        readonly property bool isPreview: root.previewPath() === modelData
        width: 144
        height: 84
        radius: Style.cornerRadius
        clip: true
        color: Util.alpha(root.fg, 0.06)
        border.width: isPreview || isDefault ? 2 : 0
        border.color: isDefault && !isPreview ? Util.alpha(root.fg, 0.35) : root.accent
        Image {
          anchors.fill: parent
          source: {
            if (Model.isLivePath(modelData)) {
              var poster = root.livePoster(modelData)
              return poster ? Util.fileUrl(poster) : ""
            }
            return Util.fileUrl(modelData)
          }
          fillMode: Image.PreserveAspectCrop
          asynchronous: true
          cache: true
          sourceSize.width: 288
          sourceSize.height: 168
        }
        Rectangle {
          visible: isAppPreview ? false : root.isLiveBackground(modelData)
          anchors.left: parent.left
          anchors.bottom: parent.bottom
          anchors.margins: 3
          height: Style.space(16)
          width: liveLab.implicitWidth + Style.space(8)
          radius: Style.cornerRadius
          color: Util.alpha(root.bg, 0.72)
          Text {
            id: liveLab
            textFormat: Text.PlainText
            anchors.centerIn: parent
            text: "Live"
            color: root.fg
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }
        Rectangle {
          visible: isAppPreview
          anchors.left: parent.left
          anchors.bottom: parent.bottom
          anchors.margins: 3
          height: Style.space(16)
          width: appsLab.implicitWidth + Style.space(8)
          radius: Style.cornerRadius
          color: Util.alpha(root.bg, 0.72)
          Text {
            id: appsLab
            textFormat: Text.PlainText
            anchors.centerIn: parent
            text: "Apps"
            color: root.fg
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
        }
        Rectangle {
          z: 2
          visible: !isAppPreview
          anchors.right: parent.right
          anchors.top: parent.top
          anchors.margins: 3
          width: Style.space(18)
          height: Style.space(18)
          radius: Style.cornerRadius
          color: Util.alpha(root.bg, 0.72)
          Text {
            textFormat: Text.PlainText
            anchors.centerIn: parent
            text: isDefault ? "★" : "☆"
            color: isDefault ? root.accent : root.muted
            font.pixelSize: Style.font.caption
          }
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: if (svc && root.selected) svc.setDefaultWallpaper(root.selected.slug, modelData)
          }
        }
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: root.setPreviewWallpaper(modelData)
        }
      }
    }

    Row {
      Layout.fillWidth: true
      spacing: Style.space(6)
      visible: root.activeBackground().length > 0
      Rectangle {
        width: copyBgLab.implicitWidth + Style.space(16)
        height: Style.space(30)
        radius: Style.cornerRadius
        color: Util.alpha(root.fg, 0.08)
        Text {
          textFormat: Text.PlainText
          id: copyBgLab
          anchors.centerIn: parent
          text: "Copy to theme"
          color: root.fg
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            root.bgDestQuery = ""
            root.bgDestMode = "copy"
            root.bgDestPath = root.activeBackground()
          }
        }
      }
      Rectangle {
        visible: root.activeBackgroundOwned()
        width: moveBgLab.implicitWidth + Style.space(16)
        height: Style.space(30)
        radius: Style.cornerRadius
        color: Util.alpha(root.fg, 0.08)
        Text {
          textFormat: Text.PlainText
          id: moveBgLab
          anchors.centerIn: parent
          text: "Move to theme"
          color: root.fg
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            root.bgDestQuery = ""
            root.bgDestMode = "move"
            root.bgDestPath = root.activeBackground()
          }
        }
      }
      Rectangle {
        visible: root.activeBackgroundOwned()
        width: delBgLab.implicitWidth + Style.space(16)
        height: Style.space(30)
        radius: Style.cornerRadius
        color: Util.alpha(root.fg, 0.08)
        Text {
          textFormat: Text.PlainText
          id: delBgLab
          anchors.centerIn: parent
          text: "Delete background"
          color: root.fg
          font.family: root.fontFamily
          font.pixelSize: Style.font.caption
        }
        MouseArea {
          anchors.fill: parent
          cursorShape: Qt.PointingHandCursor
          onClicked: {
            root.confirmBgPath = root.activeBackground()
            root.confirmBg = true
          }
        }
      }
    }

    Text {
      textFormat: Text.PlainText
      visible: root.activeBackground().length > 0 && !root.activeBackgroundOwned()
      Layout.fillWidth: true
      wrapMode: Text.WordWrap
      text: "Packaged wallpaper. Copy it into a theme. Move and delete stay on wallpapers you own."
      color: root.muted
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }

    Text {
      textFormat: Text.PlainText
      visible: !!(svc && svc.actionError)
      Layout.fillWidth: true
      wrapMode: Text.WordWrap
      text: svc ? svc.actionError : ""
      color: root.accent
      font.family: root.fontFamily
      font.pixelSize: Style.font.caption
    }

    Flow {
      Layout.fillWidth: true
      spacing: Style.space(6)

      Repeater {
        model: [
          { id: "folder", label: "Move to folder" },
          { id: "fav", label: "Favorite" },
          { id: "aether", label: "Edit in Aether" },
          { id: "open-folder", label: "Open folder" },
          { id: "hide", label: "Hide" },
          { id: "show", label: "Show" },
          { id: "random", label: "Random favorite" },
          { id: "update", label: "Check git themes" },
          { id: "rename", label: "Rename" },
          { id: "remove", label: "Delete from OS" },
          { id: "apply", label: "Apply theme" }
        ]
        delegate: Rectangle {
          required property var modelData
          visible: {
            if (!root.selected && modelData.id !== "random") return false
            if (modelData.id === "aether") return !!(svc && svc.aetherAvailable)
            if (modelData.id === "hide") return root.config.hidden.indexOf(root.selectedSlug) < 0
            if (modelData.id === "show") return root.config.hidden.indexOf(root.selectedSlug) >= 0
            if (modelData.id === "update") return !!(root.selected && root.selected.git)
            if (modelData.id === "rename") return Model.canRenameTheme(root.selected)
            if (modelData.id === "remove") return !!(svc && Model.canDeleteFromOs(root.selected, svc.currentSlug))
            if (modelData.id === "random") return !!(root.config.favorites && root.config.favorites.length)
            return true
          }
          width: btnLabel.implicitWidth + Style.space(16)
          height: Style.space(30)
          radius: Style.cornerRadius
          color: modelData.id === "apply" ? Util.alpha(root.accent, 0.28) : Util.alpha(root.fg, 0.08)
          Text {
            textFormat: Text.PlainText
            id: btnLabel
            anchors.centerIn: parent
            text: {
              if (modelData.id === "fav" && root.config.favorites.indexOf(root.selectedSlug) >= 0)
                return "Unfavorite"
              return modelData.label
            }
            color: root.fg
            font.family: root.fontFamily
            font.pixelSize: Style.font.caption
          }
          MouseArea {
            anchors.fill: parent
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              if (!svc) return
              if (modelData.id === "folder" && selectedSlug) root.openAssignModal(selectedSlug)
              else if (modelData.id === "fav" && selectedSlug) svc.toggleFavorite(selectedSlug)
              else if (modelData.id === "aether" && root.selected) svc.openAether(root.selected)
              else if (modelData.id === "open-folder" && root.selected) svc.openThemeFolder(root.selected)
              else if (modelData.id === "hide" && selectedSlug) svc.toggleHidden(selectedSlug)
              else if (modelData.id === "show" && selectedSlug) svc.toggleHidden(selectedSlug)
              else if (modelData.id === "random") svc.randomFavorite()
              else if (modelData.id === "update") svc.updateGitThemes()
              else if (modelData.id === "rename" && root.selected) {
                root.promptKind = "theme"
                root.promptText = root.selected.name || root.selected.slug
                    }
              else if (modelData.id === "remove") root.confirmRemove = true
              else if (modelData.id === "apply") root.applySelected()
            }
          }
        }
      }
    }
  }
}
