import AVFoundation
import Foundation

enum ZyraSound {
    case bgmBattle
    case slash
    case hit
    case critical
    case fireball
    case impact
    case miss
    case alert
    case victory
    case defeat
    case button
    case submit
    case combo
    case superMove
    case strokeDing

    var resource: (name: String, ext: String) {
        switch self {
        case .bgmBattle: return ("bgm_battle", "mp3")
        case .slash: return ("sfx_slash", "m4a")
        case .hit: return ("sfx_hit", "m4a")
        case .critical: return ("sfx_critical", "m4a")
        case .fireball: return ("sfx_fireball", "m4a")
        case .impact: return ("sfx_impact", "m4a")
        case .miss: return ("sfx_miss", "m4a")
        case .alert: return ("beep-warning", "mp3")
        case .victory: return ("sfx_victory", "m4a")
        case .defeat: return ("sfx_defeat", "m4a")
        case .button: return ("sfx_button", "m4a")
        case .submit: return ("sfx_submit", "m4a")
        case .combo: return ("sfx_combo", "m4a")
        case .superMove: return ("sfx_super", "m4a")
        case .strokeDing: return ("sfx_stroke_ding", "m4a")
        }
    }

    var defaultVolume: Float {
        switch self {
        case .bgmBattle: return 0.42
        case .critical, .superMove: return 0.95
        case .slash, .hit: return 0.85
        case .fireball, .impact, .miss, .alert: return 0.8
        case .victory, .defeat: return 0.9
        case .button, .submit, .combo: return 0.7
        case .strokeDing: return 0.35
        }
    }
}

final class AudioManager {
    static let shared = AudioManager()

    private var bgmPlayer: AVAudioPlayer?
    private var sfxPlayers: [AVAudioPlayer] = []
    private var loopingSFXPlayer: AVAudioPlayer?
    private var enabled = true

    private init() {
        configureSession()
    }

    /// iPad 真机需 playback 类别；首次交互后再激活更可靠。
    func configureSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            try session.setActive(true, options: [])
        } catch {
            try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try? session.setActive(true)
        }
    }

    func ensurePlaybackActive(bgmVolume: Float = 0.48) {
        configureSession()
        if bgmPlayer?.isPlaying != true {
            playBGM(volume: bgmVolume)
        }
    }

    func setEnabled(_ value: Bool) {
        enabled = value
        if !value { stopBGM() }
    }

    func playBGM(_ sound: ZyraSound = .bgmBattle, volume: Float? = nil) {
        guard enabled else { return }
        configureSession()
        let res = sound.resource
        guard let url = Bundle.main.url(forResource: res.name, withExtension: res.ext) else { return }

        if bgmPlayer?.url == url, bgmPlayer?.isPlaying == true {
            bgmPlayer?.volume = volume ?? sound.defaultVolume
            return
        }

        guard let player = try? AVAudioPlayer(contentsOf: url) else { return }
        player.numberOfLoops = -1
        player.volume = volume ?? sound.defaultVolume
        player.prepareToPlay()
        player.play()
        bgmPlayer = player
    }

    func stopBGM(fadeOut: TimeInterval = 0.3) {
        guard let player = bgmPlayer, player.isPlaying else {
            bgmPlayer = nil
            return
        }
        if fadeOut <= 0 {
            player.stop()
            bgmPlayer = nil
            return
        }
        let steps = 6
        let interval = fadeOut / Double(steps)
        for i in 0..<steps {
            DispatchQueue.main.asyncAfter(deadline: .now() + interval * Double(i)) {
                player.volume = max(0, player.volume - Float(1.0 / Float(steps)))
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + fadeOut) {
            player.stop()
            if self.bgmPlayer === player { self.bgmPlayer = nil }
        }
    }

    func playSFX(_ sound: ZyraSound, volume: Float? = nil) {
        guard enabled else { return }
        configureSession()
        let res = sound.resource
        guard let url = Bundle.main.url(forResource: res.name, withExtension: res.ext) else { return }
        guard let player = try? AVAudioPlayer(contentsOf: url) else { return }
        player.volume = volume ?? sound.defaultVolume
        player.prepareToPlay()
        player.play()
        sfxPlayers.append(player)
        sfxPlayers.removeAll { !$0.isPlaying }
    }

    /// 循环播放 SFX（用于 ALERT 警告阶段），调用 `stopLoopingSFX()` 结束。
    func playLoopingSFX(_ sound: ZyraSound, volume: Float? = nil) {
        guard enabled else { return }
        configureSession()
        stopLoopingSFX(fadeOut: 0)
        let res = sound.resource
        guard let url = Bundle.main.url(forResource: res.name, withExtension: res.ext) else { return }
        guard let player = try? AVAudioPlayer(contentsOf: url) else { return }
        player.numberOfLoops = -1
        player.volume = volume ?? sound.defaultVolume
        player.prepareToPlay()
        player.play()
        loopingSFXPlayer = player
    }

    func stopLoopingSFX(fadeOut: TimeInterval = 0.12) {
        guard let player = loopingSFXPlayer else { return }
        if fadeOut <= 0 {
            player.stop()
            loopingSFXPlayer = nil
            return
        }
        let startVolume = player.volume
        let steps = 4
        let interval = fadeOut / Double(steps)
        for i in 1...steps {
            DispatchQueue.main.asyncAfter(deadline: .now() + interval * Double(i)) { [weak player] in
                player?.volume = max(0, startVolume * Float(1 - Float(i) / Float(steps)))
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + fadeOut) { [weak self] in
            player.stop()
            if self?.loopingSFXPlayer === player {
                self?.loopingSFXPlayer = nil
            }
        }
    }
}
