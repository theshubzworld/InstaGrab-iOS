// Keep one path to each tab. Returning Home always clears the path.
struct TabHistory {
    private var path = [0]
    var current: Int { path.last ?? 0 }
    mutating func select(_ next: Int) {
        if let index = path.firstIndex(of: next) {
            path.removeSubrange((index + 1)..<path.count)
        } else { path.append(next) }
    }
    mutating func back() {
        if path.count > 1 { path.removeLast() }
    }
}
