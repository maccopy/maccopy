struct PopoverActions {
    var close: () -> Void
    var openSettings: () -> Void

    static let none = PopoverActions(close: {}, openSettings: {})
}
