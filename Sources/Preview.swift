import SwiftUI
import AVFoundation

extension Color {
    init(hex: UInt32) {
        self.init(red: Double(hex >> 16) / 255, green: Double(hex >> 8 & 255) / 255,
                  blue: Double(hex & 255) / 255)
    }
    static let ink = Color(hex: 0x142f32)
    static let quiet = Color(hex: 0x536968)
    static let ocean = Color(hex: 0x007765)
    static let foam = Color(hex: 0x91f3ca)
}

struct CameraFeed: NSViewRepresentable {
    let session: AVCaptureSession

    final class Surface: NSView {
        let video = AVCaptureVideoPreviewLayer()
        override func layout() {
            super.layout()
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            video.frame = bounds
            CATransaction.commit()
        }
    }

    func makeNSView(context: Context) -> Surface {
        let view = Surface()
        view.wantsLayer = true
        view.video.session = session
        view.video.videoGravity = .resizeAspect
        if let link = view.video.connection, link.isVideoMirroringSupported {
            link.automaticallyAdjustsVideoMirroring = false
            link.isVideoMirrored = true
        }
        view.layer?.addSublayer(view.video)
        return view
    }

    func updateNSView(_ nsView: Surface, context: Context) {}
    static func dismantleNSView(_ view: Surface, coordinator: ()) {
        view.video.session = nil
    }
}

struct Mascot: View {
    let style: Shrimp.Style
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var start = Date()

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0, paused: reduceMotion || style == .icon)) { timeline in
            Canvas { context, size in
                let seconds = reduceMotion ? 0 : max(0, timeline.date.timeIntervalSince(start))
                context.withCGContext { cg in
                    let scale = min(size.width / (style == .desk ? 384 : 256), size.height / 256)
                    cg.translateBy(x: size.width/2 - (style == .desk ? 180 : 128)*scale,
                                   y: size.height/2 - 128*scale)
                    cg.scaleBy(x: scale, y: scale)
                    Shrimp(c: cg).draw(time: seconds, style: style)
                }
            }
        }
        .accessibilityLabel("NanoShrimp, a sleepy shrimp sitting up straight")
    }
}

struct DeskScene: View {
    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x123438), Color(hex: 0x14514d)],
                           startPoint: .topLeading, endPoint: .bottomTrailing)
            Canvas { context, size in
                for i in 0..<23 {
                    for j in 0..<15 {
                        let x = CGFloat(20+i*20), y = CGFloat(20+j*20)
                        if hypot(x-240, y-160) > 165 {
                            let point = CGRect(x: x-1, y: y-1, width: 2, height: 2)
                            context.fill(Path(ellipseIn: point), with: .color(Color.foam.opacity(0.22)))
                        }
                    }
                }
            }
            Circle().fill(Color(hex: 0x215c56)).frame(width: 275, height: 275)
            Circle().stroke(Color.foam.opacity(0.36), style: StrokeStyle(lineWidth: 1, dash: [2,6]))
                .frame(width: 300, height: 300)
            Mascot(style: .desk).padding(.vertical, 14)
        }
    }
}
