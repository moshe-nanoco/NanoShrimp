struct Jokes {
    static let lines = [
        "Your chair has a back. It would love to meet yours.",
        "You’re one bad email away from becoming a shrimp.",
        "You can zoom in with ⌘+. You don’t have to use your neck.",
        "Your spine just typed a question mark.",
        "Your nose is about to click something.",
        "The webcam can see what you had for lunch.",
        "You’re close enough to hear the pixels.",
        "You paid for the whole chair. Try the back half.",
        "Your shoulders are trying to become earrings.",
        "That’s a lovely croissant. Now try sitting upright.",
        "The screen has asked for a little personal space.",
        "Good news. Your forehead is almost at the finish line."
    ]

    private var remaining = [String]()
    private(set) var current = ""

    mutating func advance() {
        if remaining.isEmpty {
            remaining = Self.lines.shuffled()
            if remaining.last == current { remaining.swapAt(0, remaining.count - 1) }
        }
        current = remaining.removeLast()
    }
}
