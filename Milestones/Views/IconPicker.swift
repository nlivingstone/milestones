import SwiftUI

struct IconPicker: View {
    @Binding var selection: String

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 8), count: 8)

    var body: some View {
        LazyVGrid(columns: columns, spacing: 8) {
            ForEach(MilestoneIcon.options) { option in
                Button {
                    selection = option.symbol
                } label: {
                    MilestoneIconImage(symbol: option.symbol, size: 14)
                        .frame(width: 34, height: 34)
                        .foregroundStyle(selection == option.symbol ? Color.white : Color.primary)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(selection == option.symbol ? Color.accentColor : Color.primary.opacity(0.06))
                        )
                }
                .buttonStyle(.plain)
                .help(option.label)
                .accessibilityLabel(option.label)
                .accessibilityAddTraits(selection == option.symbol ? .isSelected : [])
            }
        }
        .padding(.vertical, 2)
    }
}
