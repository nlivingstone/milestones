import SwiftUI

struct MilestoneDateTimePicker: View {
    @Binding var date: Date
    @State private var visibleMonth: Date
    @State private var showingMonthPicker = false
    @State private var showingCalendar: Bool
    @State private var showingTime: Bool

    private let calendar = Calendar.current

    init(date: Binding<Date>, previewCalendarOpen: Bool = false, previewTimeOpen: Bool = false) {
        _date = date
        _visibleMonth = State(initialValue: date.wrappedValue)
        _showingCalendar = State(initialValue: previewCalendarOpen)
        _showingTime = State(initialValue: previewTimeOpen)
    }

    var body: some View {
        VStack(spacing: 0) {
            Button {
                visibleMonth = date
                showingMonthPicker = false
                showingTime = false
                showingCalendar = true
            } label: {
                HStack(spacing: 12) {
                    Text("Date")
                        .font(.system(size: 13))
                        .foregroundStyle(.primary)
                    Spacer(minLength: 8)
                    Text(date, format: .dateTime.month(.abbreviated).day().year())
                        .font(.system(size: 13))
                        .foregroundStyle(.secondary)
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.tertiary)
                }
                .padding(.horizontal, 12)
                .frame(minHeight: 36)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .popover(isPresented: $showingCalendar, arrowEdge: .bottom) {
                calendarPopover
            }

            Rectangle()
                .fill(Color.primary.opacity(0.08))
                .frame(height: 1)
                .padding(.leading, 12)

            HStack(spacing: 8) {
                Button {
                    showingCalendar = false
                    showingTime = true
                } label: {
                    HStack(spacing: 12) {
                        Text("Time")
                            .font(.system(size: 13))
                            .foregroundStyle(.primary)
                        Spacer(minLength: 8)
                        Text(date, format: .dateTime.hour().minute())
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.tertiary)
                    }
                    .frame(maxWidth: .infinity, minHeight: 36)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .frame(maxWidth: .infinity)
                .popover(isPresented: $showingTime, arrowEdge: .bottom) {
                    MilestoneTimePickerPopover(date: clampedDate)
                }

                Button("Now") {
                    date = Date()
                    visibleMonth = date
                    showingMonthPicker = false
                    showingCalendar = false
                    showingTime = false
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
            .padding(.leading, 12)
            .padding(.trailing, 10)
            .frame(minHeight: 36)
        }
        .padding(.vertical, 4)
        .onAppear(perform: clampIfNeeded)
        .onChange(of: date) { _, newValue in
            if newValue > Date() {
                date = Date()
            }
        }
    }

    private var calendarPopover: some View {
        Group {
            if showingMonthPicker {
                monthYearPicker
            } else {
                calendarGrid
            }
        }
        .frame(width: 292)
        .padding(14)
        .onAppear {
            visibleMonth = date
            showingMonthPicker = false
        }
    }

    private var clampedDate: Binding<Date> {
        Binding(
            get: { date },
            set: { date = min($0, Date()) }
        )
    }

    private var calendarGrid: some View {
        VStack(spacing: 10) {
            HStack(spacing: 6) {
                Button {
                    showingMonthPicker = true
                } label: {
                    HStack(spacing: 4) {
                        Text(visibleMonth, format: .dateTime.month(.wide).year())
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.primary)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.accentColor)
                    }
                }
                .buttonStyle(.plain)

                Spacer()

                monthShiftButton(systemName: "chevron.left", enabled: true, help: "Previous month") {
                    shiftMonth(-1)
                }

                monthShiftButton(systemName: "chevron.right", enabled: canAdvanceMonth, help: "Next month") {
                    shiftMonth(1)
                }
            }

            HStack(spacing: 0) {
                ForEach(weekdaySymbols, id: \.self) { symbol in
                    Text(symbol)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 0), count: 7), spacing: 3) {
                ForEach(daysInMonth) { day in
                    dayCell(day)
                }
            }
        }
    }

    private var monthYearPicker: some View {
        VStack(spacing: 10) {
            HStack {
                Button {
                    showingMonthPicker = false
                } label: {
                    HStack(spacing: 4) {
                        Text(visibleMonth, format: .dateTime.month(.wide).year())
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.primary)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Color.accentColor)
                    }
                }
                .buttonStyle(.plain)

                Spacer()

                monthShiftButton(systemName: "chevron.left", enabled: true, help: "Previous year") {
                    shiftYear(-1)
                }

                monthShiftButton(systemName: "chevron.right", enabled: canAdvanceYear, help: "Next year") {
                    shiftYear(1)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 6), count: 3), spacing: 6) {
                ForEach(1...12, id: \.self) { month in
                    let selected = calendar.component(.month, from: visibleMonth) == month
                    let enabled = isMonthEnabled(month)
                    Button {
                        setMonth(month)
                        showingMonthPicker = false
                    } label: {
                        Text(calendar.shortMonthSymbols[month - 1])
                            .font(.system(size: 12, weight: selected ? .semibold : .regular))
                            .foregroundStyle(monthForeground(selected: selected, enabled: enabled))
                            .frame(maxWidth: .infinity)
                            .frame(height: 28)
                            .background(
                                selected ? Color.accentColor.opacity(0.18) : Color.primary.opacity(0.05),
                                in: RoundedRectangle(cornerRadius: 7, style: .continuous)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(!enabled)
                }
            }
        }
    }

    @ViewBuilder
    private func dayCell(_ day: CalendarDay) -> some View {
        if let value = day.date {
            let selected = calendar.isDate(value, inSameDayAs: date)
            let enabled = !isFutureDay(value)
            Button {
                select(value)
            } label: {
                Text("\(calendar.component(.day, from: value))")
                    .font(.system(size: 14))
                    .foregroundStyle(dayForeground(selected: selected, enabled: enabled))
                    .frame(width: 28, height: 28)
                    .background {
                        if selected {
                            Circle()
                                .fill(Color.accentColor.opacity(0.22))
                        }
                    }
                    .frame(maxWidth: .infinity)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(!enabled)
        } else {
            Color.clear
                .frame(height: 28)
        }
    }

    private func monthShiftButton(systemName: String, enabled: Bool, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(enabled ? Color.accentColor : Color.secondary.opacity(0.45))
                .frame(width: 24, height: 24)
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .help(help)
    }

    private var weekdaySymbols: [String] {
        let symbols = calendar.shortStandaloneWeekdaySymbols
        let start = calendar.firstWeekday - 1
        return Array(symbols[start...] + symbols[..<start]).map { $0.uppercased() }
    }

    private var daysInMonth: [CalendarDay] {
        guard let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: visibleMonth)),
              let dayRange = calendar.range(of: .day, in: .month, for: monthStart) else {
            return []
        }

        let weekday = calendar.component(.weekday, from: monthStart)
        let leading = (weekday - calendar.firstWeekday + 7) % 7
        var days: [CalendarDay] = (0..<leading).map { CalendarDay(id: "empty-\($0)", date: nil) }

        for day in dayRange {
            if let value = calendar.date(byAdding: .day, value: day - 1, to: monthStart) {
                days.append(CalendarDay(id: "day-\(day)", date: value))
            }
        }
        return days
    }

    private var canAdvanceMonth: Bool {
        monthStart(for: visibleMonth) < monthStart(for: Date())
    }

    private var canAdvanceYear: Bool {
        calendar.component(.year, from: visibleMonth) < calendar.component(.year, from: Date())
    }

    private func isFutureDay(_ day: Date) -> Bool {
        calendar.startOfDay(for: day) > calendar.startOfDay(for: Date())
    }

    private func isMonthEnabled(_ month: Int) -> Bool {
        let now = Date()
        let visibleYear = calendar.component(.year, from: visibleMonth)
        let currentYear = calendar.component(.year, from: now)
        if visibleYear < currentYear { return true }
        if visibleYear > currentYear { return false }
        return month <= calendar.component(.month, from: now)
    }

    private func monthStart(for value: Date) -> Date {
        calendar.date(from: calendar.dateComponents([.year, .month], from: value)) ?? value
    }

    private func dayForeground(selected: Bool, enabled: Bool) -> Color {
        if !enabled { return Color.secondary.opacity(0.35) }
        return selected ? Color.accentColor : Color.primary
    }

    private func monthForeground(selected: Bool, enabled: Bool) -> Color {
        if !enabled { return Color.secondary.opacity(0.35) }
        return selected ? Color.accentColor : Color.primary
    }

    private func select(_ day: Date) {
        guard !isFutureDay(day) else { return }
        var components = calendar.dateComponents([.year, .month, .day], from: day)
        let time = calendar.dateComponents([.hour, .minute, .second], from: date)
        components.hour = time.hour
        components.minute = time.minute
        components.second = time.second
        if let combined = calendar.date(from: components) {
            date = min(combined, Date())
        }
        showingCalendar = false
    }

    private func shiftMonth(_ value: Int) {
        guard let next = calendar.date(byAdding: .month, value: value, to: visibleMonth) else { return }
        if value > 0 && monthStart(for: next) > monthStart(for: Date()) { return }
        visibleMonth = next
    }

    private func shiftYear(_ value: Int) {
        guard let next = calendar.date(byAdding: .year, value: value, to: visibleMonth) else { return }
        if value > 0 && calendar.component(.year, from: next) > calendar.component(.year, from: Date()) { return }
        visibleMonth = next
        if !isMonthEnabled(calendar.component(.month, from: visibleMonth)) {
            setMonth(calendar.component(.month, from: Date()))
        }
    }

    private func setMonth(_ month: Int) {
        guard isMonthEnabled(month) else { return }
        var components = calendar.dateComponents([.year, .month], from: visibleMonth)
        components.month = month
        components.day = 1
        if let next = calendar.date(from: components) {
            visibleMonth = next
        }
    }

    private func clampIfNeeded() {
        if date > Date() {
            date = Date()
        }
        visibleMonth = date
    }
}

private struct CalendarDay: Identifiable {
    let id: String
    let date: Date?
}
