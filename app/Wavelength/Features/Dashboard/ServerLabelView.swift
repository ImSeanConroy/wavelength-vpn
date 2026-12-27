//
//  ServerLabelView.swift
//  Wavelength
//
//  Created by Sean Conroy on 27/12/2026.
//

import SwiftUI

struct ServerLabel: View {
    let server: VPNServer

    var body: some View {
        HStack(spacing: 14) {
            Text(server.flag)
                .font(.largeTitle)
                .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 2) {
                Text(server.city)
                    .font(.headline)
                    .foregroundStyle(AppTheme.ink)
                Text(server.country)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.inkSoft)
            }
        }
    }
}

/// An arc that circles the power button while connecting or disconnecting.
struct ProgressRing: View {

    let reduceMotion: Bool

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { context in
            let turn = context.date.timeIntervalSinceReferenceDate
                .truncatingRemainder(dividingBy: 1.4) / 1.4

            Circle()
                .trim(from: 0, to: 0.28)
                .stroke(
                    AppTheme.ink,
                    style: StrokeStyle(lineWidth: 5, lineCap: .round)
                )
                .rotationEffect(.degrees(turn * 360))
                .padding(10)
        }
        .accessibilityHidden(true)
    }
}

struct PressableStyle: ButtonStyle {

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}
