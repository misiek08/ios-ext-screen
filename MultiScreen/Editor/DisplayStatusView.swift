import SwiftUI

/// Connection state of the external display and the scene shown on it.
struct DisplayStatusView: View {
    @Environment(SceneStore.self) private var store
    @Environment(ExternalDisplayMonitor.self) private var display

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Image(systemName: display.isConnected ? "tv.fill" : "tv")
                    .font(.title2)
                    .foregroundStyle(display.isConnected ? Color.green : Color.secondary)
                    .frame(width: 32)

                VStack(alignment: .leading, spacing: 2) {
                    Text(display.isConnected ? "Ekran zewnętrzny podłączony" : "Brak ekranu zewnętrznego")
                        .font(.headline)
                    Text(detail)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            if let active = store.activeScene {
                HStack {
                    Label {
                        Text("Na ekranie: ") + Text(active.name).bold()
                    } icon: {
                        Image(systemName: "play.rectangle.fill")
                            .foregroundStyle(.green)
                    }
                    .font(.subheadline)
                    .lineLimit(1)

                    Spacer()

                    Button("Zatrzymaj", role: .destructive) {
                        store.activate(nil)
                    }
                    .buttonStyle(.bordered)
                    .controlSize(.small)
                }
            }
        }
        .padding(.vertical, 4)
    }

    private var detail: String {
        if let primary = display.primary {
            let w = Int(primary.pixelSize.width)
            let h = Int(primary.pixelSize.height)
            return "Rozdzielczość \(w) × \(h)"
        }
        return "Podłącz monitor lub telewizor (USB‑C / HDMI) albo włącz AirPlay → Duplikowanie ekranu."
    }
}
