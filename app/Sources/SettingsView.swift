import StoreKit
import SwiftUI

/// The fourth tab: the plan, how the reader looks, and the small print.
struct SettingsView: View {
    @ObservedObject private var pro = ProStore.shared
    @State private var reading = false

    var body: some View {
        NavigationStack {
            Form {
                if ProStore.canSell {
                    Section {
                        ProRow()
                        if !pro.isPro {
                            Button("Restore Purchases") { Task { try? await AppStore.sync(); await pro.refresh() } }
                        } else if !pro.isEarly {
                            Link("Manage Subscription", destination: URL(string: "https://apps.apple.com/account/subscriptions")!)
                        }
                    } footer: { ProFooter() }
                }
                Section { Button("Reading and daily verse") { reading = true } }
                Section {
                    Link("Privacy", destination: ProPlan.app.privacy)
                    Link("Terms of Use", destination: URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!)
                    Link("Support", destination: URL(string: "https://elah.jaybulb.com/support")!)
                    LabeledContent("Version", value: RootView.version)
                } footer: { Text("Your highlights and notes stay on this device.") }
            }
            .formStyle(.grouped)
            .navigationTitle("Settings")
            .sheet(isPresented: $reading) {
                NavigationStack {
                    ScrollView { ReadingSettings() }
                        .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Done") { reading = false } } }
                }
                #if os(macOS)
                .frame(width: 440, height: 620)
                #endif
            }
        }
    }
}
