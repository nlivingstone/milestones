import SwiftUI

struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @State private var since = Date()
    @State private var title = "Smoke-free"
    @State private var icon = "lungs.fill"
    @State private var didLoad = false

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("A quiet count, always in view")
                    .font(.system(size: 22, weight: .semibold))
                Text("Milestones lives in the menu bar and keeps track of the time since a moment that matters. You can add more later.")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            MilestoneDateTimePicker(date: $since)
                .background(Color.primary.opacity(0.035), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(Color.primary.opacity(0.12), lineWidth: 1)
                }

            VStack(alignment: .leading, spacing: 6) {
                Text("Name")
                    .font(.system(size: 12, weight: .medium))
                TextField("Smoke-free", text: $title)
                    .textFieldStyle(.roundedBorder)
                    .onChange(of: title) { _, newValue in
                        if icon == "lungs.fill" || icon == MilestoneIcon.defaultSymbol {
                            icon = MilestoneIcon.suggested(for: newValue)
                        }
                    }
            }

            VStack(alignment: .leading, spacing: 8) {
                Text("Icon")
                    .font(.system(size: 12, weight: .medium))
                IconPicker(selection: $icon)
            }

            HStack {
                Spacer()
                Button("Start Counting") {
                    model.completeSetup(since: since, title: title, icon: icon)
                    WindowPresenter.shared.closeOnboarding()
                }
                .keyboardShortcut(.defaultAction)
                .buttonStyle(.borderedProminent)
            }
        }
        .padding(24)
        .frame(width: 480, height: 620, alignment: .topLeading)
        .onAppear(perform: loadDefaults)
    }

    private func loadDefaults() {
        guard !didLoad else { return }
        didLoad = true
        if let imported = model.importedSuggestion {
            since = imported.since
            title = imported.title
            icon = MilestoneIcon.suggested(for: imported.title)
        } else if let existing = model.selectedMilestone {
            since = existing.since
            title = existing.title
            icon = existing.icon
        } else {
            since = Date()
            title = "Smoke-free"
            icon = "lungs.fill"
        }
    }
}
