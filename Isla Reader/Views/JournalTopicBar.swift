import SwiftUI

struct JournalTopicBar<Topic: Hashable>: View {
    let options: [Topic]
    @Binding var selection: Topic
    let title: (Topic) -> String
    let identifier: (Topic) -> String

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(options, id: \.self) { option in
                        let selected = selection == option
                        Button {
                            selection = option
                        } label: {
                            Text(verbatim: title(option))
                                .font(.subheadline.weight(selected ? .bold : .medium))
                                .foregroundStyle(selected ? LanReadColors.ink : LanReadColors.secondary)
                                .fixedSize(horizontal: true, vertical: false)
                                .padding(.horizontal, 6)
                                .frame(minWidth: 44, minHeight: 44)
                                .contentShape(Rectangle())
                                .overlay(alignment: .bottom) {
                                    if selected {
                                        Capsule().fill(LanReadColors.accent).frame(height: 2)
                                    }
                                }
                        }
                        .buttonStyle(.plain)
                        .accessibilityAddTraits(selected ? .isSelected : [])
                        .accessibilityIdentifier(identifier(option))
                        .id(option)
                    }
                }
            }
            .overlay(alignment: .bottom) {
                Rectangle().fill(LanReadColors.rule).frame(height: 0.7)
            }
            .onAppear { proxy.scrollTo(selection) }
            .onChange(of: selection) { option in
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                    proxy.scrollTo(option)
                }
            }
        }
    }
}
