import QtQuick
import QtMultimedia

// Plays one muted live background or intro clip in the theme preview. The strip stays a still.
Item {
  id: root

  property string fileUrl: ""
  property bool playing: true
  property bool looping: true
  readonly property bool failed: player.error !== MediaPlayer.NoError
  signal finished()

  function syncPlayback() {
    if (!root.fileUrl) {
      player.stop()
      return
    }
    if (root.playing) player.play()
    else player.pause()
  }

  onPlayingChanged: syncPlayback()

  MediaPlayer {
    id: player
    source: root.fileUrl
    loops: root.looping ? MediaPlayer.Infinite : 1
    videoOutput: output

    onSourceChanged: root.syncPlayback()
    onMediaStatusChanged: {
      if (!root.looping && mediaStatus === MediaPlayer.EndOfMedia)
        root.finished()
    }
  }

  VideoOutput {
    id: output
    anchors.fill: parent
    visible: !root.failed
    fillMode: VideoOutput.PreserveAspectFit
  }

  Component.onCompleted: root.syncPlayback()
}
