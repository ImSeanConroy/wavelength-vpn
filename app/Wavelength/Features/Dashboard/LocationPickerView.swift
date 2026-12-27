//
//  LocationPickerView.swift
//  Wavelength
//
//  Created by Sean Conroy on 27/12/2026.
//

import SwiftUI
import NetworkExtension

struct LocationPickerView: View {

    @Binding var selectedServerID: String
    let status: NEVPNStatus
    let connectedPing: Int?
    let onDisconnect: () -> Void

    @State private var pings: [String: Int] = [:]

    @Environment(\.dismiss) private var dismiss

    private var canChange: Bool {
        status == .disconnected || status == .invalid
    }

    private var servers: [VPNServer] {
        ServerCatalog.servers.sorted { $0.city < $1.city }
    }

    var body: some View {
        NavigationStack {
            List {
                if !canChange {
                    Section {
                        lockedNotice
                    }
                    .listRowBackground(AppTheme.sky)
                }

                Section("All locations") {
                    ForEach(servers) { server in
                        row(for: server)
                    }
                }
                .listRowBackground(AppTheme.panel)
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.mist)
            .task { await measurePings() }
            .navigationTitle("Locations")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .tint(AppTheme.ink)
    }

    private var lockedNotice: some View {
        HStack {
            Text("Disconnect to change location")
                .font(.subheadline)
            Spacer()
            if status == .connected {
                Button("Disconnect") { onDisconnect() }
                    .font(.subheadline.weight(.semibold))
                    .buttonStyle(.borderless)
            } else {
                ProgressView()
            }
        }
        .foregroundStyle(AppTheme.ink)
    }

    private func row(for server: VPNServer) -> some View {
        let isSelected = server.id == selectedServerID

        return Button {
            selectedServerID = server.id
            dismiss()
        } label: {
            HStack(spacing: 14) {
                ServerLabel(server: server)
                Spacer(minLength: 8)
                Text(ping(for: server).map { "\($0) ms" } ?? "–")
                    .font(.subheadline.weight(.semibold).monospacedDigit())
                    .foregroundStyle(AppTheme.inkSoft)
                    .contentTransition(.numericText())
                Image(systemName: "checkmark")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(AppTheme.ink)
                    .opacity(isSelected ? 1 : 0)
                    .accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .disabled(!canChange)
        .opacity(canChange || isSelected ? 1 : 0.5)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    // MARK: Ping

    private func ping(for server: VPNServer) -> Int? {
        if status == .connected, server.id == selectedServerID, let connectedPing {
            return connectedPing
        }
        return pings[server.id]
    }

    private func measurePings() async {
        await withTaskGroup(of: (String, Int?).self) { group in
            for server in servers {
                let id = server.id, host = server.host
                group.addTask {
                    let milliseconds = await Task.detached { Pinger.ping(host) }.value
                    return (id, milliseconds.map { max(1, Int($0.rounded())) })
                }
            }
            for await (id, ping) in group {
                withAnimation { pings[id] = ping }
            }
        }
    }
}
