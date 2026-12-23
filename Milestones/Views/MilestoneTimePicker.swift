import AppKit
import SwiftUI

struct MilestoneTimePickerPopover: View {
    @Binding var date: Date
    @State private var focusedUnit: TimeUnit = .hour
    @State private var editingUnit: TimeUnit?
    @State private var editText = ""
    @FocusState private var editFocused: Bool

    private let calendar = Calendar.current

    var body: some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                TimeRingDial(
                    title: "Hour",
                    valueText: padded(displayedHour),
                    progress: hourProgress,
                    isFocused: focusedUnit == .hour,
                    isEditing: editingUnit == .hour,
                    editText: $editText,
                    editFocused: $editFocused,
                    accessibilityID: "hour-dial",
                    onFocus: { focusedUnit = .hour },
                    onBeginEditing: { beginEditing(.hour) },
                    onCommitEditing: commitEditing,
                    onScrub: scrubHour,
                    onStep: { stepHour($0) }
                )

                Text(":")
                    .font(.system(size: 28, weight: .semibold, design: .rounded))
                    .foregroundStyle(.secondary)
                    .offset(y: -8)

                TimeRingDial(
                    title: "Minute",
                    valueText: padded(calendar.component(.minute, from: date)),
                    progress: minuteProgress,
                    isFocused: focusedUnit == .minute,
                    isEditing: editingUnit == .minute,
                    editText: $editText,
                    editFocused: $editFocused,
                    accessibilityID: "minute-dial",
                    onFocus: { focusedUnit = .minute },
                    onBeginEditing: { beginEditing(.minute) },
                    onCommitEditing: commitEditing,
                    onScrub: scrubMinute,
                    onStep: { stepMinute($0) }
                )
            }

            if usesTwelveHourClock {
                periodControl
            }

            Text("Drag a ring, scroll, or click a number to type")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
        }
        .frame(width: 308)
        .padding(.horizontal, 14)
        .padding(.vertical, 16)
        .focusable()
        .focusEffectDisabled()
        .onKeyPress(.leftArrow) {
            focusedUnit = .hour
            return .handled
        }
        .onKeyPress(.rightArrow) {
            focusedUnit = .minute
            return .handled
        }
        .onKeyPress(.upArrow) {
            stepFocused(1)
            return .handled
        }
        .onKeyPress(.downArrow) {
            stepFocused(-1)
            return .handled
        }
        .onAppear { focusedUnit = .hour }
    }

    private var periodControl: some View {
        HStack(spacing: 0) {
            periodSegment("AM", selected: !isPM, enabled: isPeriodEnabled(pm: false)) {
                setPeriod(pm: false)
            }
            periodSegment("PM", selected: isPM, enabled: isPeriodEnabled(pm: true)) {
                setPeriod(pm: true)
            }
        }
        .padding(3)
        .background(Color.primary.opacity(0.08), in: Capsule())
        .frame(width: 168)
    }

    private func periodSegment(_ title: String, selected: Bool, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(selected ? Color.white : (enabled ? Color.primary : Color.secondary.opacity(0.4)))
                .frame(maxWidth: .infinity)
                .frame(height: 26)
                .background(selected ? Color.accentColor : Color.clear, in: Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
    }

    private var displayedHour: Int {
        let hour = calendar.component(.hour, from: date)
        guard usesTwelveHourClock else { return hour }
        let twelve = hour % 12
        return twelve == 0 ? 12 : twelve
    }

    private var isPM: Bool {
        calendar.component(.hour, from: date) >= 12
    }

    private var usesTwelveHourClock: Bool {
        let format = DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: .autoupdatingCurrent) ?? ""
        return format.contains("a")
    }

    private var hourProgress: Double {
        if usesTwelveHourClock {
            return Double(displayedHour % 12) / 12
        }
        return Double(calendar.component(.hour, from: date)) / 24
    }

    private var minuteProgress: Double {
        Double(calendar.component(.minute, from: date)) / 60
    }

    private var isSelectedDayToday: Bool {
        calendar.isDateInToday(date)
    }

    private func padded(_ value: Int) -> String {
        String(format: "%02d", value)
    }

    private func isHourEnabled(_ hour: Int) -> Bool {
        guard isSelectedDayToday else { return true }
        return combinedDate(hour: hour, minute: 0, pm: usesTwelveHourClock ? isPM : nil) <= Date()
    }

    private func isMinuteEnabled(_ minute: Int) -> Bool {
        guard isSelectedDayToday else { return true }
        return combinedDate(hour: displayedHour, minute: minute, pm: usesTwelveHourClock ? isPM : nil) <= Date()
    }

    private func isPeriodEnabled(pm: Bool) -> Bool {
        guard usesTwelveHourClock else { return true }
        guard isSelectedDayToday else { return true }
        if !pm { return true }
        return combinedDate(hour: 12, minute: 0, pm: true) <= Date()
    }

    private func scrubHour(progress: Double) {
        focusedUnit = .hour
        editingUnit = nil
        if usesTwelveHourClock {
            let raw = Int((progress * 12).rounded()) % 12
            let hour = raw == 0 ? 12 : raw
            setHour(nearestEnabledHour(hour))
        } else {
            let hour = Int((progress * 24).rounded()) % 24
            setHour(nearestEnabledHour(hour))
        }
    }

    private func scrubMinute(progress: Double) {
        focusedUnit = .minute
        editingUnit = nil
        let minute = Int((progress * 60).rounded()) % 60
        setMinute(nearestEnabledMinute(minute))
    }

    private func nearestEnabledHour(_ hour: Int) -> Int {
        if isHourEnabled(hour) { return hour }
        let values = usesTwelveHourClock ? Array(1...12) : Array(0...23)
        return values.last(where: { $0 <= hour && isHourEnabled($0) }) ?? values.first(where: isHourEnabled) ?? displayedHour
    }

    private func nearestEnabledMinute(_ minute: Int) -> Int {
        if isMinuteEnabled(minute) { return minute }
        return (0...59).last(where: { $0 <= minute && isMinuteEnabled($0) }) ?? calendar.component(.minute, from: date)
    }

    private func stepHour(_ delta: Int) {
        focusedUnit = .hour
        let values = usesTwelveHourClock ? Array(1...12) : Array(0...23)
        guard let index = values.firstIndex(of: displayedHour) else { return }
        for offset in 1...values.count {
            let next = values[(index + delta * offset + values.count * 8) % values.count]
            if isHourEnabled(next) {
                setHour(next)
                return
            }
        }
    }

    private func stepMinute(_ delta: Int) {
        focusedUnit = .minute
        let current = calendar.component(.minute, from: date)
        for offset in 1...60 {
            let next = (current + delta * offset + 60) % 60
            if isMinuteEnabled(next) {
                setMinute(next)
                return
            }
        }
    }

    private func stepFocused(_ delta: Int) {
        if focusedUnit == .hour {
            stepHour(delta)
        } else {
            stepMinute(delta)
        }
    }

    private func setHour(_ hour: Int) {
        guard isHourEnabled(hour) else { return }
        apply(hour: hour, minute: calendar.component(.minute, from: date), pm: usesTwelveHourClock ? isPM : nil)
    }

    private func setMinute(_ minute: Int) {
        guard isMinuteEnabled(minute) else { return }
        apply(hour: displayedHour, minute: minute, pm: usesTwelveHourClock ? isPM : nil)
    }

    private func setPeriod(pm: Bool) {
        guard isPeriodEnabled(pm: pm) else { return }
        apply(hour: displayedHour, minute: calendar.component(.minute, from: date), pm: pm)
    }

    private func apply(hour: Int, minute: Int, pm: Bool?) {
        var hour24 = hour
        if let pm {
            hour24 = hour % 12
            if pm { hour24 += 12 }
        }
        var components = calendar.dateComponents([.year, .month, .day], from: date)
        components.hour = hour24
        components.minute = minute
        components.second = 0
        guard let next = calendar.date(from: components) else { return }
        date = min(next, Date())
    }

    private func combinedDate(hour: Int, minute: Int, pm: Bool?) -> Date {
        var hour24 = hour
        if let pm {
            hour24 = hour % 12
            if pm { hour24 += 12 }
        }
        var components = calendar.dateComponents([.year, .month, .day], from: date)
        components.hour = hour24
        components.minute = minute
        components.second = 0
        return calendar.date(from: components) ?? date
    }

    private func beginEditing(_ unit: TimeUnit) {
        focusedUnit = unit
        editingUnit = unit
        editText = unit == .hour ? padded(displayedHour) : padded(calendar.component(.minute, from: date))
        editFocused = true
    }

    private func commitEditing() {
        guard let unit = editingUnit else { return }
        let parsed = Int(editText.filter(\.isNumber))
        if unit == .hour {
            let maxHour = usesTwelveHourClock ? 12 : 23
            let minHour = usesTwelveHourClock ? 1 : 0
            let hour = min(max(parsed ?? displayedHour, minHour), maxHour)
            setHour(nearestEnabledHour(hour))
        } else {
            let minute = min(max(parsed ?? calendar.component(.minute, from: date), 0), 59)
            setMinute(nearestEnabledMinute(minute))
        }
        editingUnit = nil
        editFocused = false
    }
}

private enum TimeUnit {
    case hour
    case minute
}

private struct TimeRingDial: View {
    let title: String
    let valueText: String
    let progress: Double
    let isFocused: Bool
    let isEditing: Bool
    @Binding var editText: String
    var editFocused: FocusState<Bool>.Binding
    let accessibilityID: String
    let onFocus: () -> Void
    let onBeginEditing: () -> Void
    let onCommitEditing: () -> Void
    let onScrub: (Double) -> Void
    let onStep: (Int) -> Void

    @State private var hovering = false
    @State private var dragging = false

    private let size: CGFloat = 118

    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(Color.primary.opacity(isFocused || hovering ? 0.07 : 0.045))

                Circle()
                    .stroke(Color.primary.opacity(0.08), lineWidth: 7)

                if progress > 0.001 {
                    Circle()
                        .trim(from: 0, to: progress)
                        .stroke(
                            Color.accentColor.opacity(isFocused ? 1 : 0.82),
                            style: StrokeStyle(lineWidth: 7, lineCap: .round)
                        )
                        .rotationEffect(.degrees(-90))
                        .animation(.spring(response: 0.28, dampingFraction: 0.86), value: progress)
                }

                ForEach(0..<12, id: \.self) { index in
                    Capsule()
                        .fill(Color.primary.opacity(index.isMultiple(of: 3) ? 0.28 : 0.14))
                        .frame(width: 1.5, height: index.isMultiple(of: 3) ? 7 : 4)
                        .offset(y: -size / 2 + 16)
                        .rotationEffect(.degrees(Double(index) / 12 * 360))
                }

                handle

                if isEditing {
                    TextField("", text: $editText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 28, weight: .semibold, design: .rounded).monospacedDigit())
                        .multilineTextAlignment(.center)
                        .focused(editFocused)
                        .frame(width: 58)
                        .onSubmit(onCommitEditing)
                        .onChange(of: editFocused.wrappedValue) { _, focused in
                            if !focused { onCommitEditing() }
                        }
                        .onChange(of: editText) { _, newValue in
                            let digits = String(newValue.filter(\.isNumber).prefix(2))
                            if digits != newValue {
                                editText = digits
                            }
                        }
                } else {
                    Text(valueText)
                        .font(.system(size: 30, weight: .semibold, design: .rounded).monospacedDigit())
                        .foregroundStyle(.primary)
                        .contentTransition(.numericText())
                        .animation(.snappy(duration: 0.18), value: valueText)
                }
            }
            .frame(width: size, height: size)
            .contentShape(Circle())
            .overlay {
                DialInteractionSurface(
                    accessibilityID: accessibilityID,
                    onHover: { hovering = $0 },
                    onClick: { location in
                        onFocus()
                        if isCenter(location) {
                            onBeginEditing()
                        }
                    },
                    onDrag: { location in
                        dragging = true
                        onFocus()
                        onScrub(progress(for: location, in: CGSize(width: size, height: size)))
                    },
                    onDragEnded: { dragging = false },
                    onStep: onStep
                )
                .allowsHitTesting(!isEditing)
            }
            .scaleEffect(dragging ? 1.03 : 1)
            .animation(.spring(response: 0.24, dampingFraction: 0.8), value: dragging)

            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(isFocused ? Color.accentColor : Color.secondary)
        }
    }

    private var handle: some View {
        Circle()
            .fill(Color.accentColor)
            .frame(width: dragging ? 16 : 13, height: dragging ? 16 : 13)
            .overlay {
                Circle()
                    .strokeBorder(Color.white.opacity(0.9), lineWidth: 2)
            }
            .shadow(color: Color.accentColor.opacity(0.35), radius: dragging ? 6 : 3, y: 1)
            .offset(y: -size / 2 + 3.5)
            .rotationEffect(.degrees(progress * 360))
            .animation(.spring(response: 0.28, dampingFraction: 0.86), value: progress)
    }

    private func isCenter(_ location: CGPoint) -> Bool {
        let dx = location.x - size / 2
        let dy = location.y - size / 2
        return hypot(dx, dy) < 28
    }

    private func progress(for location: CGPoint, in size: CGSize) -> Double {
        let dx = location.x - size.width / 2
        let dy = location.y - size.height / 2
        var angle = atan2(dx, -dy)
        if angle < 0 { angle += 2 * .pi }
        return Double(angle / (2 * .pi))
    }
}

private struct DialInteractionSurface: NSViewRepresentable {
    var accessibilityID: String
    var onHover: (Bool) -> Void
    var onClick: (CGPoint) -> Void
    var onDrag: (CGPoint) -> Void
    var onDragEnded: () -> Void
    var onStep: (Int) -> Void

    func makeNSView(context: Context) -> DialInteractionNSView {
        let view = DialInteractionNSView()
        view.setAccessibilityIdentifier(accessibilityID)
        view.onHover = onHover
        view.onClick = onClick
        view.onDrag = onDrag
        view.onDragEnded = onDragEnded
        view.onStep = onStep
        return view
    }

    func updateNSView(_ nsView: DialInteractionNSView, context: Context) {
        nsView.setAccessibilityIdentifier(accessibilityID)
        nsView.onHover = onHover
        nsView.onClick = onClick
        nsView.onDrag = onDrag
        nsView.onDragEnded = onDragEnded
        nsView.onStep = onStep
    }
}

private final class DialInteractionNSView: NSView {
    var onHover: ((Bool) -> Void)?
    var onClick: ((CGPoint) -> Void)?
    var onDrag: ((CGPoint) -> Void)?
    var onDragEnded: (() -> Void)?
    var onStep: ((Int) -> Void)?

    private var dragStart: NSPoint?
    private var dragged = false
    private var accum: CGFloat = 0
    private var tracking: NSTrackingArea?

    override var isFlipped: Bool { true }

    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    override func updateTrackingAreas() {
        super.updateTrackingAreas()
        if let tracking {
            removeTrackingArea(tracking)
        }
        let area = NSTrackingArea(
            rect: bounds,
            options: [.mouseEnteredAndExited, .activeInKeyWindow, .inVisibleRect],
            owner: self,
            userInfo: nil
        )
        addTrackingArea(area)
        tracking = area
    }

    override func resetCursorRects() {
        addCursorRect(bounds, cursor: .openHand)
    }

    override func mouseEntered(with event: NSEvent) {
        onHover?(true)
    }

    override func mouseExited(with event: NSEvent) {
        onHover?(false)
    }

    override func mouseDown(with event: NSEvent) {
        dragStart = convert(event.locationInWindow, from: nil)
        dragged = false
        NSCursor.closedHand.push()
    }

    override func mouseDragged(with event: NSEvent) {
        guard let dragStart else { return }
        let point = convert(event.locationInWindow, from: nil)
        if hypot(point.x - dragStart.x, point.y - dragStart.y) > 3 {
            dragged = true
        }
        if dragged {
            onDrag?(point)
        }
    }

    override func mouseUp(with event: NSEvent) {
        NSCursor.pop()
        let point = convert(event.locationInWindow, from: nil)
        if dragged {
            onDragEnded?()
        } else {
            onClick?(point)
        }
        dragStart = nil
        dragged = false
    }

    override func scrollWheel(with event: NSEvent) {
        accum += event.scrollingDeltaY
        let threshold: CGFloat = 8
        while accum >= threshold {
            onStep?(-1)
            accum -= threshold
        }
        while accum <= -threshold {
            onStep?(1)
            accum += threshold
        }
    }
}
