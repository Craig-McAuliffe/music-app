import Foundation

/// Pure queue logic: ordering, shuffle and repeat, with no I/O.
/// Line-for-line port of the Kotlin `PlayQueue`; keep the two in step.
public struct PlayQueue {
    public private(set) var tracks: [Track] = []
    /// Play order as indices into `tracks`. Identity when shuffle is off.
    private var order: [Int] = []
    private var position = -1
    public private(set) var shuffle = false
    public var repeatMode: RepeatMode = .off
    private var rng: SeededGenerator

    /// Pass a seed for repeatable shuffles in tests.
    public init(seed: UInt64 = UInt64.random(in: .min ... .max)) { self.rng = SeededGenerator(seed: seed) }

    public var currentIndex: Int { order.indices.contains(position) ? order[position] : -1 }
    public var current: Track? { tracks.indices.contains(currentIndex) ? tracks[currentIndex] : nil }

    public mutating func set(_ newTracks: [Track], startIndex: Int = 0) {
        tracks = newTracks
        rebuildOrder(keep: newTracks.isEmpty ? -1 : min(max(startIndex, 0), newTracks.count - 1))
    }

    public mutating func setShuffle(_ enabled: Bool) {
        guard enabled != shuffle else { return }
        shuffle = enabled
        rebuildOrder(keep: currentIndex)
    }

    /// Next track for an explicit "next" press. Repeat-one is ignored, as users expect.
    public mutating func next() -> Track? { advance(userInitiated: true) }

    /// Next track when the current one ends on its own.
    public mutating func onTrackEnded() -> Track? { advance(userInitiated: false) }

    public mutating func previous() -> Track? {
        guard !order.isEmpty else { return nil }
        if position > 0 { position -= 1 }
        else if repeatMode == .all { position = order.count - 1 }
        else { position = 0 }
        return current
    }

    public mutating func jump(to index: Int) -> Track? {
        guard let p = order.firstIndex(of: index) else { return nil }
        position = p
        return current
    }

    private mutating func advance(userInitiated: Bool) -> Track? {
        guard !order.isEmpty else { return nil }
        if !userInitiated && repeatMode == .one { return current }
        if position < order.count - 1 { position += 1; return current }
        if repeatMode == .all {
            if shuffle { rebuildOrder(keep: -1) }
            position = 0
            return current
        }
        return nil
    }

    private mutating func rebuildOrder(keep: Int) {
        let indices = Array(tracks.indices)
        if shuffle {
            var rest = indices.filter { $0 != keep }
            rest.shuffle(using: &rng)
            order = indices.contains(keep) ? [keep] + rest : rest
        } else {
            order = indices
        }
        if indices.contains(keep) { position = order.firstIndex(of: keep) ?? 0 }
        else { position = order.isEmpty ? -1 : 0 }
    }
}

/// Small deterministic generator (SplitMix64), so tests can fix the shuffle order.
struct SeededGenerator: RandomNumberGenerator {
    private var state: UInt64
    init(seed: UInt64) { state = seed }
    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }
}
