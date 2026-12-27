//
//  DashboardView.swift
//  Wavelength
//
//  Created by Sean Conroy on 27/12/2026.
//

import NetworkExtension
import SwiftUI
import UIKit

// MARK: - Dashboard

struct DashboardView: View {

    @Environment(VPNManager.self) private var vpn
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @AppStorage("selectedServerID")
    private var selectedServerID = "fra"

    @State private var showingLocations = false
    @State private var showingDetails = false
    @State private var showingKey = false

    private var selectedServer: VPNServer? {
        ServerCatalog.server(id: selectedServerID)
    }

    private var status: NEVPNStatus { vpn.status }

    private var isBusy: Bool { [.connecting, .disconnecting, .reasserting].contains(status) }

    private var isOff: Bool { status == .disconnected || status == .invalid }

    // MARK: Body

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 32) {
                    statusHeader
                    powerButton
                    infoPanel
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 24)
            }
            .background {
                DiagonalBackground()
                    .ignoresSafeArea()
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(.hidden, for: .navigationBar)
            .toolbar { toolbarContent }
            .sheet(isPresented: $showingLocations) {
                LocationPickerView(
                    selectedServerID: $selectedServerID,
                    status: status,
                    connectedPing: vpn.pingMs,
                    onDisconnect: vpn.disconnect
                )
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
            }
            .sheet(isPresented: $showingKey) {
                SettingsView()
                    .presentationDetents([.medium, .large])
                    .presentationDragIndicator(.visible)
            }
        }
        .tint(AppTheme.ink)
        .task { await vpn.load() }
        .animation(.easeInOut(duration: 0.25), value: status)
    }

    // MARK: Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {

        ToolbarItem(placement: .principal) {
            Text("Wavelength VPN")
                .font(.system(.headline, design: .rounded))
                .foregroundStyle(AppTheme.ink)
        }

        ToolbarItem(placement: .topBarTrailing) {
            Button("Device key", systemImage: "key") {
                showingKey = true
            }
        }

    }

    // MARK: Status Header

    private var statusHeader: some View {
        VStack(alignment: .leading, spacing: 6) {

            Text(status.label)
                .font(.system(.largeTitle, design: .rounded).weight(.bold))
                .foregroundStyle(AppTheme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .accessibilityAddTraits(.isHeader)

            Text(status.description)
                .font(.body)
                .foregroundStyle(AppTheme.inkSoft)

            if let error = vpn.lastError, isOff {
                Label(error, systemImage: "exclamationmark.triangle")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.ink)
                    .padding(.top, 2)
            }

            Group {
                if let connectedDate = vpn.connectedDate {
                    Text(connectedDate, style: .timer)
                } else {
                    Text(verbatim: "0:00")
                }
            }
            .font(.title3.weight(.semibold).monospacedDigit())
            .foregroundStyle(AppTheme.ink)
            .padding(.top, 2)
            .opacity(status == .connected ? 1 : 0)
            .accessibilityHidden(status != .connected)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Power Button

    private var powerButton: some View {
        Button(action: toggleConnection) {
            ZStack {

                Circle()
                    .fill(isOff ? AppTheme.ink : AppTheme.panel)

                if isBusy {
                    ProgressRing(reduceMotion: reduceMotion)
                }

                VStack(spacing: 10) {
                    Image(systemName: "power")
                        .font(.system(size: 52, weight: .medium))

                    Text(buttonTitle)
                        .font(.system(size: 17, weight: .semibold))
                }
                .foregroundStyle(isOff ? AppTheme.panel : AppTheme.ink)
                .opacity(isBusy ? 0.45 : 1)
            }
            .frame(width: 184, height: 184)
            .contentShape(Circle())
        }
        .buttonStyle(PressableStyle())
        // Connecting stays tappable so a stuck attempt can be cancelled.
        .disabled(status == .disconnecting || selectedServer == nil)
        .frame(maxWidth: .infinity)
        .accessibilityLabel(buttonTitle)
        .accessibilityValue(status.label)
    }

    private var buttonTitle: String {
        switch status {
        case .connected: "Disconnect"
        case .connecting, .reasserting: "Cancel"
        case .disconnecting: " "
        default: "Connect"
        }
    }

    // MARK: Info Panel

    private var infoPanel: some View {
        VStack(spacing: 0) {
            locationRow
            Divider()
            speedRow
            Divider()
            detailsSection
        }
        .background(
            AppTheme.panel,
            in: RoundedRectangle(cornerRadius: 24, style: .continuous)
        )
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var locationRow: some View {
        Button {
            showingLocations = true
        } label: {
            HStack(spacing: 14) {

                if let server = selectedServer {
                    ServerLabel(server: server)
                } else {
                    Text("Choose a location")
                        .font(.headline)
                        .foregroundStyle(AppTheme.ink)
                }

                Spacer(minLength: 8)

                if let ping = vpn.pingMs {
                    Text("\(ping) ms")
                        .font(.subheadline.weight(.semibold).monospacedDigit())
                        .foregroundStyle(AppTheme.ink)
                        .contentTransition(.numericText())
                        .accessibilityLabel("Ping \(ping) milliseconds")
                }

                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(AppTheme.inkSoft)
            }
            .padding(18)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint("Shows all locations")
    }

    private var speedRow: some View {
        HStack(spacing: 0) {
            speed("Download", icon: "arrow.down", value: vpn.downloadMbps)
            Divider()
            speed("Upload", icon: "arrow.up", value: vpn.uploadMbps)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    private func speed(_ title: String, icon: String, value: Double?) -> some View {
        VStack(alignment: .leading, spacing: 4) {

            Label(title, systemImage: icon)
                .font(.subheadline)
                .foregroundStyle(AppTheme.inkSoft)

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value.map { String(format: "%.1f", $0) } ?? "–")
                    .font(.title2.weight(.semibold).monospacedDigit())
                    .foregroundStyle(AppTheme.ink)
                    .contentTransition(.numericText())

                if value != nil {
                    Text("Mbps")
                        .font(.footnote)
                        .foregroundStyle(AppTheme.inkSoft)
                }
            }
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .accessibilityElement(children: .combine)
    }

    private var detailsSection: some View {
        VStack(spacing: 0) {

            Button {
                withAnimation(.easeInOut(duration: 0.25)) {
                    showingDetails.toggle()
                }
            } label: {
                HStack {
                    Text("Connection details")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(AppTheme.ink)
                    Spacer()
                    Image(systemName: "chevron.down")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(AppTheme.inkSoft)
                        .rotationEffect(.degrees(showingDetails ? 180 : 0))
                }
                .padding(18)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(showingDetails ? "Expanded" : "Collapsed")

            if showingDetails {
                VStack(spacing: 14) {
                    detailRow("Protocol", value: "WireGuard")
                    detailRow("Encryption", value: "ChaCha20-Poly1305")
                    detailRow("Server", value: selectedServer?.host ?? "–")
                    detailRow(
                        "Tunnel address",
                        value: selectedServer?.clientAddresses.first ?? "–"
                    )
                    detailRow(
                        "DNS",
                        value: status == .connected
                            ? (selectedServer?.dns.joined(separator: ", ") ?? "–")
                            : "Inactive"
                    )
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 20)
                .transition(.opacity)
            }
        }
    }

    private func detailRow(_ title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundStyle(AppTheme.inkSoft)
            Spacer()
            Text(value)
                .fontWeight(.medium)
                .foregroundStyle(AppTheme.ink)
                .textSelection(.enabled)
        }
        .font(.subheadline)
    }

    // MARK: Actions

    private func toggleConnection() {
        if status.isActive {
            vpn.disconnect()
        } else if let server = selectedServer {
            Task { await vpn.connect(to: server) }
        }
    }
}

// MARK: - Background

/// The placeholder's two diagonal bands, fixed in place for every state.
private struct DiagonalBackground: View {

    /// How far down the screen the blue begins: 0 is the top, 1 is the bottom.
    private let level: CGFloat = 0.28

    var body: some View {
        ZStack {
            AppTheme.mist
            DiagonalFill(level: level, slope: 0.27)
                .fill(AppTheme.azure)
            DiagonalFill(level: level + 0.1, slope: 0.19)
                .fill(AppTheme.sky)
        }
        .accessibilityHidden(true)
    }
}

/// Fills everything below a line that climbs from left to right.
private struct DiagonalFill: Shape {

    let level: CGFloat
    let slope: CGFloat

    func path(in rect: CGRect) -> Path {
        let middle = rect.minY + rect.height * level
        let rise = rect.width * slope / 2

        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: middle + rise))
        path.addLine(to: CGPoint(x: rect.maxX, y: middle - rise))
        path.addLine(to: CGPoint(x: rect.maxX, y: max(rect.maxY, middle + rise)))
        path.addLine(to: CGPoint(x: rect.minX, y: max(rect.maxY, middle + rise)))
        path.closeSubpath()
        return path
    }
}


// MARK: - Previews

#Preview("Light") {
    DashboardView()
        .environment(VPNManager())
}

#Preview("Dark") {
    DashboardView()
        .environment(VPNManager())
        .preferredColorScheme(.dark)
}
