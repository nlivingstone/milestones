import Foundation

struct TrackedMilestone: Identifiable, Codable, Equatable, Hashable, Sendable {
    var id: UUID
    var title: String
    var since: Date
    var icon: String

    init(
        id: UUID = UUID(),
        title: String,
        since: Date,
        icon: String = MilestoneIcon.defaultSymbol
    ) {
        self.id = id
        self.title = title
        self.since = since
        self.icon = MilestoneIcon.sanitized(icon)
    }

    var displayTitle: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Milestone" : trimmed
    }
}

enum MilestoneIcon {
    static let defaultSymbol = "flag.fill"
    static let cigaretteSymbol = "cigarette"

    struct Option: Identifiable, Hashable, Sendable {
        var id: String { symbol }
        let symbol: String
        let label: String
    }

    static let options: [Option] = [
        Option(symbol: "flag.fill", label: "Flag"),
        Option(symbol: "lungs.fill", label: "Lungs"),
        Option(symbol: cigaretteSymbol, label: "Cigarette"),
        Option(symbol: "syringe.fill", label: "Needle"),
        Option(symbol: "heart.fill", label: "Heart"),
        Option(symbol: "leaf.fill", label: "Leaf"),
        Option(symbol: "flame.fill", label: "Flame"),
        Option(symbol: "star.fill", label: "Star"),
        Option(symbol: "sparkles", label: "Sparkles"),
        Option(symbol: "figure.run", label: "Run"),
        Option(symbol: "figure.walk", label: "Walk"),
        Option(symbol: "dumbbell.fill", label: "Fitness"),
        Option(symbol: "book.fill", label: "Book"),
        Option(symbol: "graduationcap.fill", label: "Graduation"),
        Option(symbol: "briefcase.fill", label: "Work"),
        Option(symbol: "house.fill", label: "Home"),
        Option(symbol: "airplane", label: "Travel"),
        Option(symbol: "gift.fill", label: "Gift"),
        Option(symbol: "pawprint.fill", label: "Pet"),
        Option(symbol: "cup.and.saucer.fill", label: "Coffee"),
        Option(symbol: "music.note", label: "Music"),
        Option(symbol: "camera.fill", label: "Camera"),
        Option(symbol: "moon.stars.fill", label: "Night"),
        Option(symbol: "sun.max.fill", label: "Sun"),
        Option(symbol: "bolt.fill", label: "Energy"),
        Option(symbol: "checkmark.seal.fill", label: "Seal")
    ]

    static func sanitized(_ symbol: String) -> String {
        let resolved = symbol == "nosmoking" ? cigaretteSymbol : symbol
        return options.contains(where: { $0.symbol == resolved }) ? resolved : defaultSymbol
    }

    static func suggested(for title: String) -> String {
        let value = title.lowercased()
        if value.contains("smok") || value.contains("vape") || value.contains("nicotine") {
            return cigaretteSymbol
        }
        if value.contains("hrt") || value.contains("needle") || value.contains("inject")
            || value.contains("shot") || value.contains("medication") || value.contains("hormone") {
            return "syringe.fill"
        }
        if value.contains("run") || value.contains("marathon") {
            return "figure.run"
        }
        if value.contains("job") || value.contains("work") {
            return "briefcase.fill"
        }
        if value.contains("home") || value.contains("house") {
            return "house.fill"
        }
        return defaultSymbol
    }
}
