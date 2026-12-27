//
//  SettingsView.swift
//  Wavelength
//
//  Created by Sean Conroy on 27/12/2026.
//

import SwiftUI

struct SettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var publicKey = ""
    @State private var copied = false

    private var appVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
    }

    private var buildNumber: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "–"
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text(publicKey).font(.footnote.monospaced()).textSelection(.enabled)
                    Button(copied ? "Copied" : "Copy public key") {
                        UIPasteboard.general.string = publicKey
                        copied = true
                    }
                } header: {
                    Text("This device's public key")
                } footer: {
                    Text("Register this key as a peer on each Wavelength server. The private key never leaves this iPhone.")
                }
                .listRowBackground(AppTheme.panel)

                Section("About") {
                    Button {
                        openURL(URL(string: "https://www.imseanconroy.co.uk")!)
                    } label: {
                        settingsRow(title: "Website")
                    }
                    .buttonStyle(.plain)

                    Button {
                        openURL(URL(string: "https://www.x.com/imseanconroy")!)
                    } label: {
                        settingsRow(title: "Follow on X")
                    }
                    .buttonStyle(.plain)

                    LabeledContent("Compatibility") {
                        Text("iPhone")
                    }

                    LabeledContent("Developer") {
                        Text("Sean Conroy")
                    }

                    LabeledContent("Version") {
                        Text(appVersion + " (build " + buildNumber + ")")
                            .monospacedDigit()
                    }
                }
                .listRowBackground(AppTheme.panel)
            }
            .foregroundStyle(AppTheme.ink)
            .scrollContentBackground(.hidden)
            .background(AppTheme.mist)
            .navigationTitle("Device key")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
            .task { publicKey = (try? DeviceKey.publicKey()) ?? "Could not create key" }
        }
        .tint(AppTheme.ink)
    }

    private func settingsRow(title: String) -> some View {
        HStack {
            Text(title)
            Spacer()
            Image(systemName: "arrow.up.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .contentShape(Rectangle())
    }
}
