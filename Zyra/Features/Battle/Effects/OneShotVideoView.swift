import AVFoundation
import SwiftUI

/// 一次性视频播放，用于超必杀 / Boss 攻击等演出。
struct OneShotVideoView: View {
    let resourceName: String
    let fileExtension: String
    var backgroundColor: Color = .black
    var isMuted: Bool = true

    var body: some View {
        OneShotVideoPlayerRepresentable(
            resourceName: resourceName,
            fileExtension: fileExtension,
            backgroundColor: backgroundColor,
            isMuted: isMuted
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct OneShotVideoPlayerRepresentable: UIViewRepresentable {
    let resourceName: String
    let fileExtension: String
    let backgroundColor: Color
    let isMuted: Bool

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> OneShotVideoPlayerUIView {
        let view = OneShotVideoPlayerUIView(
            resourceName: resourceName,
            fileExtension: fileExtension,
            backgroundColor: UIColor(backgroundColor),
            isMuted: isMuted
        )
        context.coordinator.playerView = view
        return view
    }

    func updateUIView(_ uiView: OneShotVideoPlayerUIView, context: Context) {}

    static func dismantleUIView(_ uiView: OneShotVideoPlayerUIView, coordinator: Coordinator) {
        coordinator.playerView?.pause()
        coordinator.playerView = nil
    }

    final class Coordinator {
        weak var playerView: OneShotVideoPlayerUIView?
    }
}

private final class OneShotVideoPlayerUIView: UIView {
    private let playerLayer = AVPlayerLayer()
    private var player: AVPlayer?
    private var endObserver: NSObjectProtocol?

    init(resourceName: String, fileExtension: String, backgroundColor: UIColor = .black, isMuted: Bool = true) {
        super.init(frame: .zero)
        self.backgroundColor = backgroundColor
        isOpaque = backgroundColor.cgColor.alpha >= 1

        guard let url = Bundle.main.url(forResource: resourceName, withExtension: fileExtension) else {
            return
        }

        if !isMuted {
            AudioManager.shared.configureSession()
        }

        let item = AVPlayerItem(url: url)
        let player = AVPlayer(playerItem: item)
        player.isMuted = isMuted
        self.player = player
        playerLayer.player = player
        playerLayer.isOpaque = true
        playerLayer.backgroundColor = UIColor.black.cgColor
        playerLayer.videoGravity = .resizeAspectFill
        layer.addSublayer(playerLayer)

        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak player] _ in
            player?.pause()
        }

        player.play()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
        }
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        playerLayer.frame = bounds
    }

    func pause() {
        player?.pause()
    }
}
