import SwiftUI
import Photos
import GrabCore

struct SettingsView: View {
    let back: () -> Void
    @State private var quick = Shared.quick
    @State private var photos = Shared.photos
    @State private var key = ""
    @State private var hasKey = false
    @State private var status = ""
    @State private var photoStatus = ""
    @State private var remove = false
    @State private var sharing = Shared.group != nil
    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Label(hasKey ? "API key saved" : "API key required",
                          systemImage: hasKey ? "checkmark.circle.fill" : "key")
                    SecureField(hasKey ? "Replace saved key" : "Paste RapidAPI key", text: $key)
                        .autocorrectionDisabled().textInputAutocapitalization(.never)
                        .onSubmit(save)
                    Button(hasKey ? "Update key" : "Save key", action: save)
                        .fontWeight(.semibold)
                        .disabled(key.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    if hasKey {
                        Button("Remove saved key", role: .destructive) { remove = true }
                    }
                    if !status.isEmpty { Text(status).font(.footnote).foregroundStyle(.secondary) }
                } header: { Text("RapidAPI") } footer: {
                    Text("Use your key for instagram-scraper-api2.p.rapidapi.com. InstaGrab and its share sheet use the same Keychain entry. Lookups count toward your plan.")
                }
                Section {
                    Toggle("Quick Grab", isOn: $quick).disabled(!sharing)
                        .onChange(of: quick) { _, new in Shared.quick = new }
                    Toggle("Also save to Photos", isOn: $photos)
                        .onChange(of: photos) { _, new in Shared.photos = new }
                    if photos {
                        Button("Allow adding to Photos") {
                            Task {
                                let result = await PHPhotoLibrary.requestAuthorization(for: .addOnly)
                                photoStatus = result == .authorized || result == .limited ? "Photos enabled." :
                                    "Enable adding to Photos in iPhone Settings."
                            }
                        }
                    }
                    if !photoStatus.isEmpty { Text(photoStatus).font(.footnote) }
                } header: { Text("Downloads") } footer: {
                    Text("Quick Grab queues single items immediately when shared. Albums always show a selection first. Library retains a local copy until you remove it.")
                }
                Section("Share extension") {
                    Label(sharing ? "Shared storage connected" : "App Group unavailable",
                          systemImage: sharing ? "checkmark.circle.fill" : "exclamationmark.triangle")
                    Text(sharing ? "Share a Reel, open More and favourite InstaGrab. To save to Photos while the app is closed, grant access here first." :
                        "Check signing for both targets. Paste links on Home until sharing is available.")
                        .font(.footnote).foregroundStyle(.secondary)
                }
                Section { LabeledContent("InstaGrab", value: "1.0.1 (3) / Shubz World") }
            }
            .navigationTitle("Settings").navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .topBarLeading) { BackButton(action: back) } }
            .onAppear {
                do { hasKey = try !Shared.key().isEmpty } catch { status = error.localizedDescription }
            }
            .confirmationDialog("Delete RapidAPI key?", isPresented: $remove) {
                Button("Delete key", role: .destructive) {
                    do {
                        try Shared.saveKey("")
                        key = ""; hasKey = false; status = "Key removed."
                    } catch { status = error.localizedDescription }
                }
            }
        }
    }

    private func save() {
        do {
            let token = key.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !token.isEmpty else { return }
            try Shared.saveKey(token)
            key = ""
            hasKey = true
            status = "Saved to Keychain. Preview a post to try it."
        } catch { status = error.localizedDescription }
    }
}
