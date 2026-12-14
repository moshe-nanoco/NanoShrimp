import SwiftUI

struct ActionStyle: ButtonStyle {
    var primary = true
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(primary ? .white : Color.ocean)
            .frame(maxWidth: .infinity).frame(height: 42)
            .background(primary ? Color.ocean : Color(hex: 0xe0f3eb), in: RoundedRectangle(cornerRadius: 12))
            .opacity(!enabled ? 0.45 : configuration.isPressed ? 0.72 : 1)
            .contentShape(Rectangle())
    }
}

struct Dashboard: View {
    @ObservedObject var coach: Coach

    private var status: String {
        switch coach.mode {
        case .off: return "Camera off"
        case .starting: return "Starting camera"
        case .denied, .error: return "Camera unavailable"
        case .running:
            switch coach.monitor.state {
            case .looking: return "Waiting for you"
            case .ready: return "Camera on"
            case .calibrating: return "Calibrating"
            case .steady: return "Upright"
            case .drifting: return "Posture change"
            case .alert: return "Reminder active"
            }
        }
    }

    private var message: (String, String) {
        switch coach.mode {
        case .off:
            if coach.monitor.reference != nil {
                return ("Tracking paused", "Your saved position is ready to use again.")
            }
            return ("Set your upright position", "Start the camera, then sit upright with your face and shoulders in view.")
        case .starting: return ("Starting your camera…", "Allow camera access if macOS asks.")
        case .denied: return ("Allow camera access", "Enable NanoShrimp under Privacy & Security → Camera, then try again.")
        case .error(let text): return ("Camera unavailable", text)
        case .running:
            switch coach.monitor.state {
            case .looking: return ("Move into view", "Keep one face in the frame with light in front of you.")
            case .ready: return ("Sit comfortably upright", "Look at your screen. Hold still for 3 seconds after clicking below.")
            case .calibrating: return ("Hold that position", "NanoShrimp is learning your upright position.")
            case .steady: return ("You're in position", "NanoShrimp keeps watching when you close this window.")
            case .drifting(let value):
                let seconds = max(1, Int(ceil(coach.delay * (1 - value))))
                return ("Check your position", "Your screen will dim in \(seconds) \(seconds == 1 ? "second" : "seconds") if you stay here.")
            case .alert: return ("Time to sit upright", "Return to your saved position to clear the reminder.")
            }
        }
    }

    var body: some View {
        VStack(spacing: 22) {
            HStack(spacing: 10) {
                Mascot(style: .icon)
                    .frame(width: 42, height: 42)
                    .background(Color.ink, in: RoundedRectangle(cornerRadius: 12))
                Text("NanoShrimp").font(.system(size: 27, weight: .bold, design: .rounded))
                Spacer()
                HStack(spacing: 7) {
                    Circle().fill(statusColor).frame(width: 8, height: 8)
                    Text(status).font(.system(size: 13, weight: .medium))
                }
                .padding(.horizontal, 13).frame(height: 30)
                .background(Color.white, in: Capsule())
                if coach.active {
                    Button { coach.stop() } label: {
                        Label("Stop camera", systemImage: "stop.fill")
                    }.buttonStyle(.bordered)
                }
            }
            HStack(alignment: .top, spacing: 24) {
                VStack(alignment: .leading, spacing: 0) {
                    preview
                    Text(message.0).font(.system(size: 23, weight: .semibold)).padding(.top, 19)
                    Text(message.1).font(.system(size: 14)).foregroundStyle(Color.quiet)
                        .lineSpacing(3).frame(height: 42, alignment: .topLeading).padding(.top, 5)
                    Spacer(minLength: 8)
                    controls
                }.frame(width: 480, height: 478)
                settings.frame(width: 302, height: 478)
            }
            HStack(spacing: 6) {
                Image(systemName: "lock.fill")
                Text("Video stays on this Mac and is never recorded.")
                Spacer()
                if coach.active {
                    Text("Use the NanoShrimp menu bar icon to stop tracking.")
                }
            }.font(.system(size: 12)).foregroundStyle(Color.quiet)
        }
        .padding(.horizontal, 28).padding(.top, 8).padding(.bottom, 22)
        .foregroundStyle(Color.ink).background(Color(hex: 0xf3f6f3))
        .tint(Color.ocean).environment(\.colorScheme, .light)
        .onChange(of: coach.dim) { _, _ in coach.renderReminder(refresh: true) }
    }

    private var statusColor: Color {
        switch coach.monitor.state {
        case .alert, .drifting: return .orange
        default: return coach.mode == .running ? .ocean : .gray
        }
    }

    private var preview: some View {
        ZStack(alignment: .bottom) {
            if coach.mode == .running {
                Color.ink
                CameraFeed(session: coach.camera.session)
                if coach.monitor.state != .looking {
                    Text(coach.hasShoulders ? "Face and shoulders" : "Face only")
                        .font(.system(size: 12, weight: .medium))
                        .padding(.horizontal, 12).padding(.vertical, 7)
                        .foregroundStyle(.white).background(.black.opacity(0.62), in: Capsule())
                        .padding(.bottom, 14)
                }
            } else {
                DeskScene()
            }
            if case .calibrating(let progress) = coach.monitor.state {
                ProgressView(value: progress).tint(Color.foam).padding(.horizontal, 14).padding(.bottom, 4)
            } else if case .drifting(let progress) = coach.monitor.state {
                ProgressView(value: progress).tint(.orange).padding(.horizontal, 14).padding(.bottom, 4)
            }
        }.frame(width: 480, height: 320)
        .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    @ViewBuilder private var controls: some View {
        switch coach.mode {
        case .off, .error:
            Button { coach.start() } label: {
                Label(coach.monitor.reference == nil ? "Start camera" : "Resume tracking", systemImage: "video.fill")
            }.buttonStyle(ActionStyle())
        case .denied:
            HStack {
                Button("Camera settings") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera") {
                        NSWorkspace.shared.open(url)
                    }
                }.buttonStyle(ActionStyle())
                Button("Try again") { coach.start() }.buttonStyle(ActionStyle(primary: false))
            }
        case .starting:
            Button("Cancel") { coach.stop() }.buttonStyle(ActionStyle(primary: false))
        case .running:
            switch coach.monitor.state {
            case .looking:
                Button("Waiting for a face…") {}.buttonStyle(ActionStyle()).disabled(true)
            case .calibrating(let fraction):
                Button("Calibrating · \(Int(fraction * 100))%") {}.buttonStyle(ActionStyle()).disabled(true)
            default:
                Button { coach.calibrate() } label: {
                    Label(coach.monitor.reference == nil ? "Save upright position" : "Recalibrate",
                          systemImage: "scope")
                }.buttonStyle(ActionStyle(primary: coach.monitor.reference == nil))
            }
        }
    }

    private var settings: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Reminders").font(.system(size: 20, weight: .semibold))
            Spacer()
            Text("Sensitivity").fontWeight(.medium)
            Picker("Sensitivity", selection: $coach.sensitivity) {
                ForEach(Sensitivity.allCases, id: \.self) { Text($0.rawValue).tag($0) }
            }.labelsHidden().pickerStyle(.segmented).padding(.top, 10)
            Spacer()
            adjustment("Remind after", value: $coach.delay, limits: 2...30, step: 1, unit: " sec")
            Spacer()
            adjustment("Screen dimming", value: $coach.dim, limits: 0...100, step: 5, unit: "%")
            Spacer()
            Divider()
            Spacer()
            HStack {
                Label("Play a chime", systemImage: "speaker.wave.2")
                Spacer()
                Toggle("Play a chime", isOn: $coach.sound).labelsHidden().toggleStyle(.switch)
            }
            Spacer()
            Button { coach.preview() } label: {
                Label(coach.testing ? "End preview" : "Preview joke", systemImage: coach.testing ? "stop.fill" : "play.fill")
            }
            .buttonStyle(ActionStyle(primary: false))
            .disabled(coach.monitor.state == .alert && !coach.testing)
        }
        .font(.system(size: 14)).padding(23)
        .background(.white, in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.ink.opacity(0.08)))
    }

    private func adjustment(_ title: String, value: Binding<Double>, limits: ClosedRange<Double>,
                            step: Double, unit: String) -> some View {
        VStack(spacing: 9) {
            HStack {
                Text(title).fontWeight(.medium)
                Spacer()
                Text("\(Int(value.wrappedValue))\(unit)").monospacedDigit()
                    .foregroundStyle(Color.ocean).fontWeight(.semibold)
            }
            Slider(value: value, in: limits, step: step) { Text(title) }
                .labelsHidden().accessibilityValue("\(Int(value.wrappedValue))\(unit)")
        }
    }
}
