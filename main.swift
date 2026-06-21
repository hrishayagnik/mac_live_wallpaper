import Cocoa
import AVFoundation

// MARK: - Looping video view
// Uses AVQueuePlayer + AVPlayerLooper for gapless looping — this is the
// piece the native screensaver-as-wallpaper hack doesn't do, which is why
// that approach played once and then went black.

final class LoopingPlayerView: NSView {
    private var queuePlayer: AVQueuePlayer!
    private var playerLooper: AVPlayerLooper!
    private var playerLayer: AVPlayerLayer!

    init(frame frameRect: NSRect, videoURL: URL) {
        super.init(frame: frameRect)
        wantsLayer = true

        let item = AVPlayerItem(url: videoURL)
        let player = AVQueuePlayer()
        let looper = AVPlayerLooper(player: player, templateItem: item)

        let pLayer = AVPlayerLayer(player: player)
        pLayer.frame = bounds
        pLayer.videoGravity = .resizeAspectFill
        layer?.addSublayer(pLayer)

        queuePlayer = player
        playerLooper = looper
        playerLayer = pLayer

        player.isMuted = true
        player.play()
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) is not supported")
    }

    override func layout() {
        super.layout()
        playerLayer.frame = bounds
    }

    func play() {
        queuePlayer.play()
    }

    func pause() {
        queuePlayer.pause()
    }
}

// MARK: - Borderless window pinned at the desktop level

final class WallpaperWindow: NSWindow {
    private var playerView: LoopingPlayerView!

    init(screen: NSScreen, videoURL: URL) {
        super.init(
            contentRect: screen.frame,
            styleMask: .borderless,
            backing: .buffered,
            defer: false
        )

        setFrame(screen.frame, display: false)

        // Sit just above the desktop picture, below desktop icons.
        level = NSWindow.Level(Int(CGWindowLevelForKey(.desktopWindow)) + 1)
        collectionBehavior = [.canJoinAllSpaces, .stationary, .ignoresCycle]
        ignoresMouseEvents = true
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        canHide = false
        isReleasedWhenClosed = false

        let view = LoopingPlayerView(frame: screen.frame, videoURL: videoURL)
        view.autoresizingMask = [.width, .height]
        contentView = view
        playerView = view

        orderFront(nil)

        // Only decode/play while the desktop is actually visible — i.e. no
        // app window or full-screen app is covering this screen.
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(occlusionStateChanged),
            name: NSWindow.didChangeOcclusionStateNotification,
            object: self
        )
    }

    @objc private func occlusionStateChanged() {
        if occlusionState.contains(.visible) {
            playerView.play()
        } else {
            playerView.pause()
        }
    }

    func pausePlayback() {
        playerView.pause()
    }

    func resumePlaybackIfVisible() {
        if occlusionState.contains(.visible) {
            playerView.play()
        }
    }

    deinit {
        NotificationCenter.default.removeObserver(self)
    }
}

// MARK: - App entry point

final class AppDelegate: NSObject, NSApplicationDelegate {
    var windows: [WallpaperWindow] = []
    var videoURL: URL!

    func applicationDidFinishLaunching(_ notification: Notification) {
        guard CommandLine.arguments.count > 1 else {
            print("Usage: LiveWallpaper /path/to/video.mov")
            NSApp.terminate(nil)
            return
        }

        videoURL = URL(fileURLWithPath: CommandLine.arguments[1])
        guard FileManager.default.fileExists(atPath: videoURL.path) else {
            print("File not found at \(videoURL.path)")
            NSApp.terminate(nil)
            return
        }

        rebuildWindows()
        NSApp.setActivationPolicy(.accessory) // no Dock icon, no app switcher entry

        // Rebuild if a display is connected/disconnected (e.g. external monitor)
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(rebuildWindows),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil
        )

        // Pause fully on sleep, resume on wake (only if still visible)
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(systemWillSleep),
            name: NSWorkspace.willSleepNotification,
            object: nil
        )
        NSWorkspace.shared.notificationCenter.addObserver(
            self,
            selector: #selector(systemDidWake),
            name: NSWorkspace.didWakeNotification,
            object: nil
        )
    }

    @objc private func systemWillSleep() {
        windows.forEach { $0.pausePlayback() }
    }

    @objc private func systemDidWake() {
        windows.forEach { $0.resumePlaybackIfVisible() }
    }

    @objc private func rebuildWindows() {
        windows.forEach { $0.close() }
        windows = NSScreen.screens.map { WallpaperWindow(screen: $0, videoURL: videoURL) }
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
