import Foundation
import AVFoundation

@MainActor
final class AudioCoordinator: NSObject, AVAudioPlayerDelegate {
    private var player: AVAudioPlayer?
    private var currentPriority = 0

    func playArrivalIfNeeded() {
        play(resource: "arrival_0km", fileExtension: "wav", priority: 2)
    }

    func play114514IfNeeded() {
        play(resource: "distance_114514km", fileExtension: "mp3", priority: 3)
    }

    func playIntervalIfNeeded() {
        play(resource: "distance_interval_kankaku", fileExtension: "mp3", priority: 1)
    }

    func stop() {
        player?.stop()
        player = nil
        currentPriority = 0
        deactivateSession()
    }

    private func play(resource: String, fileExtension: String, priority: Int) {
        if let player, player.isPlaying, priority <= currentPriority {
            return
        }
        guard let url = AppResources.url(forResource: resource, withExtension: fileExtension) else {
            return
        }
        stop()
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default, options: [])
            try session.setActive(true)
            let player = try AVAudioPlayer(contentsOf: url)
            player.delegate = self
            player.prepareToPlay()
            player.play()
            self.player = player
            currentPriority = priority
        } catch {
            stop()
        }
    }

    nonisolated func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        let completedPlayerID = ObjectIdentifier(player)
        Task { @MainActor in
            guard let currentPlayer = self.player,
                  ObjectIdentifier(currentPlayer) == completedPlayerID else {
                return
            }
            self.stop()
        }
    }

    private func deactivateSession() {
        try? AVAudioSession.sharedInstance().setActive(false, options: [.notifyOthersOnDeactivation])
    }
}
