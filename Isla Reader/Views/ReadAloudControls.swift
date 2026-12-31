import SwiftUI

struct ReadAloudLicensesView: View {
    private let files = ["LICENSE", "THIRD_PARTY_NOTICES.md", "VOICE_NOTICES.md", "VOICES.md", "licenses/Apache-2.0.txt"]

    var body: some View {
        ScrollView {
            LazyVStack(alignment: .leading, spacing: 24) {
                ForEach(files, id: \.self) { file in
                    if let url = ReadAloudVoice.assets?.appendingPathComponent(file),
                       let text = try? String(contentsOf: url, encoding: .utf8) {
                        Text(verbatim: text)
                            .textSelection(.enabled)
                            .font(.footnote)
                    }
                }
            }
            .padding()
        }
        .navigationTitle("reader.speech.licenses")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct ReadAloudControls: View {
    @ObservedObject var player: ReadAloudPlayer

    var body: some View {
        HStack(spacing: 0) {
            voiceMenu
            Spacer(minLength: 0)
            control("backward.end.fill", key: "previous", action: player.previous)
                .disabled(!player.canGoBack)
            playbackButton
            control("forward.end.fill", key: "next", action: player.next)
                .disabled(!player.canGoForward)
            Spacer(minLength: 0)
            speedMenu
            control("stop.fill", key: "stop", action: player.stop)
        }
        .font(.system(size: 16, weight: .medium))
        .foregroundStyle(LanReadColors.ink)
        .frame(maxWidth: 540)
        .padding(.horizontal, 8)
        .padding(.vertical, 2)
        .frame(maxWidth: .infinity)
        .background(LanReadColors.surface)
        .overlay(alignment: .top) { Divider() }
    }

    private var voiceMenu: some View {
        let current = player.voice?.id.capitalized ?? NSLocalizedString("reader.speech.system", comment: "")
        return Menu {
            ForEach(player.voices) { preset in
                Button {
                    player.changeVoice(preset)
                } label: {
                    if player.voice == preset {
                        Label(preset.id.capitalized, systemImage: "checkmark")
                    } else {
                        Text(verbatim: preset.id.capitalized)
                    }
                }
                .accessibilityIdentifier("reader.speech.voice.\(preset.id)")
            }
        } label: {
            VStack(spacing: 1) {
                Image(systemName: "waveform")
                Text(verbatim: current)
                    .font(.system(size: 11, weight: .medium))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(width: 56, height: 44)
            .contentShape(Rectangle())
        }
        .accessibilityLabel(Text("reader.speech.voice"))
        .accessibilityValue(Text(verbatim: current))
        .accessibilityIdentifier("reader.speech.voice")
        .disabled(player.voices.isEmpty)
    }

    private var playbackButton: some View {
        let paused = player.state == .paused
        return Button(action: player.togglePlayback) {
            ZStack {
                Circle().fill(LanReadColors.accent).frame(width: 38, height: 38)
                if player.state == .preparing {
                    ProgressView().tint(LanReadColors.paper)
                } else {
                    Image(systemName: paused ? "play.fill" : "pause.fill")
                        .foregroundStyle(LanReadColors.paper)
                }
            }
            .frame(width: 48, height: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(paused ? Text("reader.speech.resume") : Text("reader.speech.pause"))
        .accessibilityValue(player.state == .preparing ? Text("reader.speech.preparing") : Text(verbatim: player.passagePosition))
        .accessibilityIdentifier("reader.speech.\(player.state.rawValue)")
    }

    private var speedMenu: some View {
        Menu {
            ForEach([Float(0.75), 1, 1.25, 1.5, 1.75, 2], id: \.self) { speed in
                Button {
                    player.setRate(speed)
                } label: {
                    if player.rate == speed {
                        Label(speedLabel(speed), systemImage: "checkmark")
                    } else {
                        Text(verbatim: speedLabel(speed))
                    }
                }
                .accessibilityIdentifier("reader.speech.rate.\(speed)")
            }
        } label: {
            Text(verbatim: speedLabel(player.rate))
                .font(.system(size: 14, weight: .semibold).monospacedDigit())
                .frame(width: 52, height: 44)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(Text("reader.speech.speed"))
        .accessibilityValue(Text(verbatim: speedLabel(player.rate)))
        .accessibilityIdentifier("reader.speech.speed")
    }

    private func speedLabel(_ speed: Float) -> String {
        speed.formatted(.number.precision(.fractionLength(0...2))) + "×"
    }

    private func control(_ icon: String, key: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).frame(width: 44, height: 44).contentShape(Rectangle())
        }
        .accessibilityLabel(Text(LocalizedStringKey("reader.speech.\(key)")))
        .accessibilityIdentifier("reader.speech.\(key)")
    }
}
