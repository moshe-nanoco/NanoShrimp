import SwiftUI
import AVFoundation

@MainActor
final class Coach: ObservableObject {
    enum Mode: Equatable {
        case off, starting, running, denied, error(String)
    }

    let camera = Camera()
    private let reminder = Reminder()
    @Published private(set) var mode = Mode.off
    @Published private(set) var monitor = Monitor()
    @Published private(set) var testing = false
    @Published private(set) var hasShoulders = false
    @Published var sensitivity = Sensitivity(rawValue: UserDefaults.standard.string(forKey: "sensitivity") ?? "") ?? .normal {
        didSet { UserDefaults.standard.set(sensitivity.rawValue, forKey: "sensitivity") }
    }
    @Published var delay = UserDefaults.standard.object(forKey: "delay") as? Double ?? 8 {
        didSet { UserDefaults.standard.set(delay, forKey: "delay") }
    }
    @Published var dim = UserDefaults.standard.object(forKey: "jokeDimming") as? Double ?? 100 {
        didSet { UserDefaults.standard.set(dim, forKey: "jokeDimming") }
    }
    @Published var sound = UserDefaults.standard.object(forKey: "sound") as? Bool ?? true {
        didSet { UserDefaults.standard.set(sound, forKey: "sound") }
    }

    private var generation = 0
    private var watchdog: Timer?
    private var testTimer: Timer?
    private var lastFrame = 0.0
    private var lastDevice: String?
    var active: Bool { mode == .running || mode == .starting }

    func start() {
        guard !active else { return }
        endTest()
        mode = .starting
        generation += 1
        let token = generation
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .video) { [weak self] allowed in
                DispatchQueue.main.async {
                    guard let self, self.generation == token else { return }
                    if allowed { self.openCamera(token) } else { self.mode = .denied }
                }
            }
        case .authorized: openCamera(token)
        default: mode = .denied
        }
    }

    private func openCamera(_ token: Int) {
        let id = AVCaptureDevice.default(for: .video)?.uniqueID
        if lastDevice != id { monitor = Monitor() }
        lastDevice = id
        lastFrame = ProcessInfo.processInfo.systemUptime
        camera.start { [weak self] event in
            guard let self, self.generation == token else { return }
            switch event {
            case .failure(let message):
                self.stop()
                self.mode = .error(message)
            case .frame(let reading, let time):
                guard ProcessInfo.processInfo.systemUptime - time < Monitor.lossTimeout else { return }
                if self.mode != .running { self.mode = .running }
                self.lastFrame = time
                self.hasShoulders = reading?.shoulderY != nil
                self.monitor.update(reading, now: time, sensitivity: self.sensitivity, delay: self.delay)
                self.renderReminder()
            }
        }
        let timer = Timer(timeInterval: 0.4, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.checkFrames() }
        }
        RunLoop.main.add(timer, forMode: .common)
        watchdog = timer
    }

    private func checkFrames() {
        let elapsed = ProcessInfo.processInfo.systemUptime - lastFrame
        if elapsed > Monitor.lossTimeout {
            monitor.loseTracking()
            renderReminder()
        }
        if elapsed > 10 {
            stop()
            mode = .error("No video received. Check your camera and try again.")
        }
    }

    func stop() {
        generation += 1
        watchdog?.invalidate()
        watchdog = nil
        mode = .off
        monitor.loseTracking()
        endTest()
        camera.stop()
    }

    func calibrate() {
        guard mode == .running, monitor.state != .looking else { return }
        monitor.calibrate()
        endTest()
    }

    func preview() {
        if testing { endTest(); return }
        testing = true
        renderReminder()
        let timer = Timer(timeInterval: 3, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated { self?.endTest() }
        }
        testTimer = timer
        RunLoop.main.add(timer, forMode: .common)
    }

    private func endTest() {
        testTimer?.invalidate()
        testTimer = nil
        testing = false
        renderReminder()
    }

    func renderReminder(refresh: Bool = false) {
        if testing || (mode == .running && monitor.state == .alert) {
            reminder.show(amount: dim, test: testing, sound: sound, refresh: refresh) { [weak self] in
                guard let self else { return }
                if self.testing { self.endTest() } else { self.stop() }
            }
        } else {
            reminder.hide()
        }
    }
}
