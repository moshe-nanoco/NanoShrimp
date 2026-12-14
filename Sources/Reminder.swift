import SwiftUI

struct JokeScreen: View {
    let joke: String
    let test: Bool
    let amount: Double
    let dismiss: () -> Void

    var body: some View {
        ZStack {
            Color.black.opacity(min(1, max(0, amount / 100)))
            VStack(spacing: 16) {
                Mascot(style: .mascot).frame(width: 134, height: 134)
                Text(joke)
                    .font(.system(size: 42, weight: .bold, design: .rounded))
                    .multilineTextAlignment(.center)
                    .lineLimit(4).minimumScaleFactor(0.55)
                    .frame(maxWidth: 660)
                Text(test ? "Preview ends in 3 seconds" : "Sit upright to bring your screen back.")
                    .font(.system(size: 19, weight: .medium))
                    .foregroundStyle(Color.foam)
                if amount >= 100 {
                    Button(test ? "End preview" : "Stop camera", action: dismiss)
                        .buttonStyle(.plain)
                        .font(.system(size: 15, weight: .medium))
                        .padding(.horizontal, 18).padding(.vertical, 10)
                        .background(.white.opacity(0.16), in: Capsule())
                }
            }
            .foregroundStyle(.white)
            .padding(24)
            .background(Color.black, in: RoundedRectangle(cornerRadius: 28))
            .padding(20)
        }
        .ignoresSafeArea()
    }
}

@MainActor
final class Reminder {
    private var panels = [NSPanel]()
    private var activeTest: Bool?
    private var jokes = Jokes()

    func show(amount: Double, test: Bool, sound: Bool, refresh: Bool = false, dismiss: @escaping () -> Void) {
        if activeTest == test && !refresh { return }
        if activeTest != test { jokes.advance() }
        let play = activeTest == nil && sound
        hide()
        activeTest = test
        for screen in NSScreen.screens {
            let panel = NSPanel(contentRect: screen.frame, styleMask: [.borderless, .nonactivatingPanel],
                                backing: .buffered, defer: false)
            panel.setFrame(screen.frame, display: false)
            panel.isOpaque = false
            panel.backgroundColor = .clear
            panel.ignoresMouseEvents = amount < 100
            panel.hasShadow = false
            panel.hidesOnDeactivate = false
            panel.level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue - 1)
            panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle, .stationary]
            panel.contentView = NSHostingView(rootView: JokeScreen(
                joke: jokes.current, test: test, amount: amount, dismiss: dismiss
            ))
            panel.orderFrontRegardless()
            panels.append(panel)
        }
        if play { NSSound(named: "Glass")?.play() }
    }

    func hide() {
        panels.forEach { $0.orderOut(nil) }
        panels.removeAll()
        activeTest = nil
    }
}
