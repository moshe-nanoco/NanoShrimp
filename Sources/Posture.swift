import Foundation

// Vision coordinates increase upwards. All measures are fractions of the image.
struct Reading {
    let faceY: Double
    let width: Double
    let shoulderY: Double?

    var neck: Double? { shoulderY.map { (faceY - $0) / width } }
}

enum Sensitivity: String, CaseIterable {
    case low = "Low", normal = "Medium", high = "High"

    var factor: Double {
        switch self {
        case .low: return 1.35
        case .normal: return 1
        case .high: return 0.75
        }
    }
}

struct Reference {
    let faceY: Double
    let width: Double
    let neck: Double?

    init(_ samples: [Reading]) {
        func median(_ values: [Double]) -> Double {
            let sorted = values.sorted()
            return sorted[sorted.count / 2]
        }
        faceY = median(samples.map(\.faceY))
        width = median(samples.map(\.width))
        let necks = samples.compactMap(\.neck)
        neck = necks.count * 2 >= samples.count ? median(necks) : nil
    }

    // A lower face, larger face, or reduced head-to-shoulder gap indicates drift.
    // Require some head movement for the shoulder cue to avoid reacting to shrugs.
    func score(_ reading: Reading, sensitivity: Sensitivity) -> Double {
        let drop = (faceY - reading.faceY) / 0.085
        let approach = (reading.width / width - 1) / 0.22
        var result = max(0, drop, approach)
        if let neck, let current = reading.neck {
            let compression = (neck - current) / 0.31
            result = max(result, min(compression, result * 2))
        }
        return result / sensitivity.factor
    }
}

struct Monitor {
    enum State: Equatable {
        case looking, ready, calibrating(Double), steady, drifting(Double), alert
    }

    private(set) var reference: Reference?
    private(set) var state = State.looking
    private var samples = [Reading]()
    private var started: TimeInterval?
    private var lastSeen: TimeInterval?
    private var driftStart: TimeInterval?
    private var filtered: Double?
    static let calibrationTime: TimeInterval = 3
    static let lossTimeout: TimeInterval = 1.2

    mutating func calibrate() {
        self = Monitor()
        state = .calibrating(0)
    }

    mutating func loseTracking() {
        lastSeen = nil
        driftStart = nil
        filtered = nil
        samples.removeAll()
        started = nil
        state = .looking
    }

    mutating func update(_ reading: Reading?, now: TimeInterval,
                         sensitivity: Sensitivity, delay: Double) {
        if let lastSeen, now - lastSeen > Self.lossTimeout { loseTracking() }
        guard let reading, reading.width > 0 else {
            // A blink or a single missed frame should not restart the countdown.
            // An active reminder, however, must clear immediately on loss.
            if state != .alert, let lastSeen, now - lastSeen < 0.45 { return }
            loseTracking()
            return
        }
        lastSeen = now
        if case .calibrating = state {
            if started == nil { started = now }
            samples.append(reading)
            let progress = (now - (started ?? now)) / Self.calibrationTime
            guard progress >= 1, samples.count >= 6 else {
                state = .calibrating(min(0.99, progress))
                return
            }
            reference = Reference(samples)
            samples.removeAll()
            state = .steady
            return
        }
        guard let reference else {
            state = .ready
            return
        }

        let score = min(3, reference.score(reading, sensitivity: sensitivity))
        let smoothed = (filtered ?? score) * 0.6 + score * 0.4
        filtered = smoothed
        // Use a lower recovery threshold so the display stays stable near the limit.
        guard smoothed >= (driftStart == nil ? 1 : 0.78) else {
            driftStart = nil
            state = .steady
            return
        }
        if driftStart == nil { driftStart = now }
        let fraction = (now - (driftStart ?? now)) / max(delay, 1)
        state = fraction >= 1 ? .alert : .drifting(fraction)
    }
}
