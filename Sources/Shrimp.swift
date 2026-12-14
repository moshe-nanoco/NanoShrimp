import CoreGraphics
import Foundation

/// The app icon, live mascot and animated GIF use the same vector drawing.
/// Coordinates use a 256-point square with the origin at the top left.
struct Shrimp {
    static let duration = 4.0
    enum Style { case icon, mascot, desk }

    private let ink = 0x21172a, white = 0xfff9ea, coral = 0xff7258
    private let red = 0xe53648, peach = 0xffb477, mint = 0x91f3ca
    private let gold = 0xffde63
    let c: CGContext
    typealias Point = CGPoint

    private func color(_ rgb: Int) -> CGColor {
        CGColor(red: CGFloat(rgb >> 16) / 255, green: CGFloat((rgb >> 8) & 255) / 255,
                blue: CGFloat(rgb & 255) / 255, alpha: 1)
    }

    private func paint(_ fill: Int, _ width: CGFloat) {
        c.setFillColor(color(fill))
        c.setStrokeColor(color(ink))
        c.setLineWidth(width)
        c.drawPath(using: width > 0 ? .fillStroke : .fill)
    }

    private func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat,
                      _ fill: Int, _ edge: CGFloat = 0) {
        c.addEllipse(in: CGRect(x: x-rx, y: y-ry, width: 2*rx, height: 2*ry))
        paint(fill, edge)
    }

    private func stroke(_ rgb: Int, _ width: CGFloat, _ path: () -> Void) {
        c.beginPath()
        path()
        c.setLineWidth(width)
        c.setStrokeColor(color(rgb))
        c.strokePath()
    }

    private func move(_ x: CGFloat, _ y: CGFloat) { c.move(to: Point(x: x, y: y)) }
    private func line(_ x: CGFloat, _ y: CGFloat) { c.addLine(to: Point(x: x, y: y)) }
    private func curve(_ x: CGFloat, _ y: CGFloat, _ a: CGFloat, _ b: CGFloat) {
        c.addQuadCurve(to: Point(x: x, y: y), control: Point(x: a, y: b))
    }

    private func star(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) {
        move(x, y-r)
        curve(x+r*0.75, y, x+1, y-1)
        curve(x, y+r, x+1, y+1)
        curve(x-r*0.75, y, x-1, y+1)
        curve(x, y-r, x-1, y-1)
        paint(gold, 0)
    }

    private func tail(_ wag: CGFloat) {
        c.saveGState()
        c.translateBy(x: 161, y: 192)
        c.rotate(by: wag)
        move(-6, 0)
        curve(12, -35, -11, -37)
        curve(29, -20, 26, -35)
        curve(59, -15, 60, -39)
        curve(46, 6, 61, -2)
        curve(31, 27, 56, 30)
        curve(-6, 0, 8, 23)
        paint(coral, 5)
        stroke(red, 5) { move(8, -1); line(26, -16); move(11, 4); line(37, 6) }
        oval(44, -16, 6, 3, peach)
        c.restoreGState()
    }

    private func segment(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ angle: CGFloat) {
        c.saveGState()
        c.translateBy(x: x, y: y)
        c.rotate(by: angle)
        oval(0, 0, r, r*0.9, coral, 5)
        stroke(red, r*0.23) { move(-r*0.30, r*0.57); curve(r*0.63, 0, r*0.46, r*0.65) }
        oval(-r*0.58, -r*0.19, r*0.15, r*0.30, peach)
        c.restoreGState()
    }

    private func feeler(_ x: CGFloat, _ y: CGFloat, _ a: CGFloat, _ b: CGFloat) {
        for (rgb, width) in [(ink, CGFloat(9)), (coral, 4)] {
            stroke(rgb, width) { move(126, 63); curve(x, y, a, b) }
        }
        oval(x, y, 6, 6, peach, 3)
    }

    private func eye(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ shut: Bool, _ shock: CGFloat) {
        if shut {
            stroke(ink, 6) { move(x-12, y); curve(x+12, y, x, y+12) }
            return
        }
        oval(x, y, r, r*1.08, white, 4.5)
        let px = x+5, py = y+4
        let radius = r*0.54 - shock*5
        oval(px, py, radius, radius, ink)
        oval(px+2, py-3, radius*0.32, radius*0.32, white)
    }

    private func head(_ slump: CGFloat, _ shock: CGFloat, _ asleep: Bool,
                      _ wink: Bool, _ swing: CGFloat) {
        c.saveGState()
        c.translateBy(x: 133 + slump*36, y: 95 + slump*54)
        c.rotate(by: slump*0.46 - 0.06)
        c.translateBy(x: -133, y: -95)
        feeler(73, 30+swing, 94, 9+swing)
        feeler(179, 23-swing, 139, 4-swing)

        // Curved shell, spiky nose and peach-colored chin.
        move(60, 111)
        curve(124, 46, 52, 43)
        curve(190, 88, 181, 44)
        line(211, 83)
        curve(193, 108, 210, 101)
        curve(144, 149, 185, 153)
        curve(60, 111, 72, 147)
        c.closePath()
        paint(coral, 5.5)
        move(93, 122)
        curve(187, 112, 140, 100)
        curve(144, 145, 176, 147)
        curve(93, 122, 109, 144)
        paint(peach, 0)
        stroke(0xffcd90, 6) { move(76, 87); curve(98, 59, 79, 68) }
        oval(78, 102, 4, 4, peach)
        oval(91, 111, 3, 3, peach)
        eye(171, 88, 19+shock*3, asleep, shock)
        eye(123, 86, 24+shock*3, asleep || wink, shock)
        oval(105, 116, 10, 5, red)
        oval(180, 115, 7, 4, red)
        if asleep || shock > 0.4 {
            oval(148, 124, 6+shock*3, 6+shock*5, ink)
        } else {
            move(131, 119)
            curve(164, 117, 146, 125)
            curve(131, 119, 150, 152)
            paint(ink, 3)
            oval(149, 131, 7, 3, 0xff6888)
        }
        c.restoreGState()
    }

    private func laptop() {
        move(184, 218); line(227, 218); line(250, 142)
        curve(258, 136, 252, 136); line(322, 136)
        curve(327, 144, 329, 136); line(302, 224)
        curve(296, 228, 302, 228); line(191, 228)
        curve(184, 218, 182, 228)
        paint(0x69bcae, 5)
        stroke(0xcaffdf, 4) { move(231, 217); line(255, 141); line(320, 141) }
        stroke(0x17454a, 4) {
            move(272, 175); line(264, 182); line(272, 189)
            move(287, 175); line(295, 182); line(287, 189)
            move(276, 193); line(283, 171)
        }
    }

    func draw(time: Double, style: Style) {
        let t = CGFloat(time.truncatingRemainder(dividingBy: Self.duration))
        func ease(_ from: CGFloat, _ to: CGFloat) -> CGFloat {
            let v = min(1, max(0, (t-from)/(to-from)))
            return v*v*(3-2*v)
        }
        let phase = t * .pi * 2 / CGFloat(Self.duration)
        let still = style == .icon
        let slump = still ? 0 : ease(0.2, 1.15) - ease(1.68, 1.98)
            - 0.14*(ease(1.85, 2.02) - ease(2.02, 2.25))
        let shock = still ? 0 : ease(1.50, 1.6) - ease(2.15, 2.38)
        let asleep = !still && t > 0.93 && t < 1.54
        let wink = !still && t > 2.68 && t < 3.05
        let wag = still ? -0.18 : 0.16*sin(phase*3) + 0.27*shock*sin(phase*10)
        c.saveGState()
        c.setLineJoin(.round)
        c.setLineCap(.round)
        if style == .desk {
            oval(169, 227, 163, 9, 0x0e3033)
            stroke(0x74bcab, 3) { move(3, 231); line(337, 231) }
        }
        tail(wag)
        segment(145, 199, 19, -1.9)
        segment(115, 202, 24, -1.45)
        segment(83, 187, 29, -0.8)
        segment(66+slump*6, 155, 33, -0.22)
        segment(78+slump*11, 118+slump*8, 37, 0.31)
        if slump > 0 {
            segment(90+slump*25, 108+slump*13, 36, 0.75)
        }
        head(slump, shock, asleep, wink, still ? 0 : 4*sin(phase*3) + 3*shock*sin(phase*13))
        if style == .desk { laptop() }

        if asleep {
            for i in 0...2 {
                let r = CGFloat(5+i*2), x = 199+CGFloat(i*21), y = 89-CGFloat(i*22)-8*ease(0.93,1.54)
                stroke(mint, 3.5) { move(x-r, y-r); line(x+r, y-r); line(x-r, y+r); line(x+r, y+r) }
            }
        } else if shock > 0.12 {
            for i in 0...2 {
                let y = 51 + 16*CGFloat(i)
                stroke(gold, 6*shock) { move(220, y); line(238, y+CGFloat(i-1)*12) }
            }
        } else if slump < 0.45 {
            let pulse: CGFloat = still ? 1 : (1-slump*2.2)*(0.86+0.14*cos(phase*4))
            star(38, 68, 13*pulse)
            star(212, 42, 18*pulse)
            star(230, 58, 7*pulse)
        }
        c.restoreGState()
    }
}
