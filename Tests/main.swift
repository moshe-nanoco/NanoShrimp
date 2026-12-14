import Foundation

let upright = Reading(faceY: 0.65, width: 0.20, shoulderY: 0.40)
let slouch = Reading(faceY: 0.53, width: 0.21, shoulderY: 0.39)
let forward = Reading(faceY: 0.64, width: 0.26, shoulderY: nil)
let slight = Reading(faceY: 0.58, width: 0.20, shoulderY: nil)
var monitor = Monitor()
var now = 0.0
func feed(_ point: Reading?, _ count: Int = 1) {
    for _ in 0..<count {
        now += 0.25
        monitor.update(point, now: now, sensitivity: .normal, delay: 5)
    }
}
feed(upright)
precondition(monitor.state == .ready)
monitor.calibrate()
feed(upright, 7)
feed(nil, 2)
precondition(monitor.state == .looking && monitor.reference == nil)
monitor.calibrate()
feed(upright, 5)
feed(slouch)
feed(upright, 7)
precondition(monitor.state == .steady && monitor.reference?.faceY == upright.faceY)
feed(slouch, 9)
feed(nil)
guard case .drifting = monitor.state else { fatalError("Short slouch") }
feed(upright, 5)
precondition(monitor.state == .steady)
feed(slouch, 26)
precondition(monitor.state == .alert)
feed(upright, 4)
precondition(monitor.state == .steady)
feed(forward, 30)
precondition(monitor.state == .alert)
feed(nil)
precondition(monitor.state == .looking)
feed(forward, 18)
now += 4
feed(forward, 5)
precondition(monitor.state != .alert)
let reference = Reference([upright])
precondition(reference.score(slight, sensitivity: .high) > 1)
precondition(reference.score(slight, sensitivity: .normal) < 1)
precondition(reference.score(Reading(faceY: 0.60, width: 0.2, shoulderY: 0.43), sensitivity: .normal) > 1)
precondition(reference.score(Reading(faceY: 0.65, width: 0.2, shoulderY: 0.51), sensitivity: .high) == 0)
precondition(Reference([forward]).neck == nil)
monitor.calibrate()
precondition(monitor.reference == nil)
print("Posture checks passed")

var jokes = Jokes()
precondition(Set(Jokes.lines).count == Jokes.lines.count)
for _ in 0..<50 {
    var seen = Set<String>()
    for _ in Jokes.lines {
        let previous = jokes.current
        jokes.advance()
        precondition(jokes.current != previous)
        precondition(seen.insert(jokes.current).inserted)
    }
}
print("Joke rotation checks passed")
