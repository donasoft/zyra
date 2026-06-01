import AVFoundation
import SwiftUI

/// 全屏循环静音视频背景，用于首页等场景。
struct LoopingVideoBackgroundView: View {
    let resourceName: String
    let fileExtension: String

    var body: some View {
        LoopingVideoPlayerRepresentable(
            resourceName: resourceName,
            fileExtension: fileExtension
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

private struct LoopingVideoPlayerRepresentable: UIViewRepresentable {
    let resourceName: String
    let fileExtension: String

    func makeCoordinator() -> Coordinator {
        Coordinator()
    }

    func makeUIView(context: Context) -> LoopingVideoPlayerUIView {
        let view = LoopingVideoPlayerUIView(
            resourceName: resourceName,
            fileExtension: fileExtension
        )
        context.coordinator.playerView = view
        return view
    }

    func updateUIView(_ uiView: LoopingVideoPlayerUIView, context: Context) {}

    static func dismantleUIView(_ uiView: LoopingVideoPlayerUIView, coordinator: Coordinator) {
        coordinator.playerView?.pause()
        coordinator.playerView = nil
    }

    final class Coordinator {
        weak var playerView: LoopingVideoPlayerUIView?
    }
}

private final class LoopingVideoPlayerUIView: UIView {
    private let playerLayer = AVPlayerLayer()
    private var playerLooper: AVPlayerLooper?
    private var queuePlayer: AVQueuePlayer?

    init(resourceName: String, fileExtension: String) {
        super.init(frame: .zero)
        backgroundColor = .clear
        isOpaque = false

        guard let url = Bundle.main.url(forResource: resourceName, withExtension: fileExtension) else {
            return
        }

        let item = AVPlayerItem(url: url)
        let player = AVQueuePlayer(playerItem: item)
        player.isMuted = true
        playerLooper = AVPlayerLooper(player: player, templateItem: item)
        queuePlayer = player
        playerLayer.player = player
        playerLayer.videoGravity = .resizeAspectFill
        layer.addSublayer(playerLayer)
        player.play()
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        playerLayer.frame = bounds
    }

    func pause() {
        queuePlayer?.pause()
    }
}
