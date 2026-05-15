//
//  PodcastDownloadDemo.swift
//  Animation
//
//  Created by Satori Tech 341 on 15/05/26.
//

import SwiftUI


enum DownloadState {
    case idle, connecting, downloading, paused, done
}

// MARK: - Main View

struct PodcastDownloadDemo: View {
    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 32) {
                PodcastRow()
                PodcastRow()
                PodcastRow()
                PodcastRow()
                Spacer()
            }
            .padding(.vertical)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
}

// MARK: - Podcast Row

struct PodcastRow: View {
    @State private var downloadState: DownloadState = .idle
    @State private var progress: Double = 0
    @State private var showToast = false
    
    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 24) {
                HStack(spacing: 14) {
                    WaveformIcon()
                    VStack(alignment: .leading, spacing: 2) {
                        Text("The Lex Fridman Podcast")
                            .font(.system(size: 15, weight: .medium))
                        Text("Ep. 420 — 2h 14m · 187 MB")
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    DownloadButton(
                        state: downloadState,
                        progress: progress,
                        onTap: handleTap
                    )
                }
                
                Button("Reset demo") {
                    resetDemo()
                }
                .font(.system(size: 13))
                .buttonStyle(.bordered)
                
            }
            .padding(20)
            .background(.background, in: RoundedRectangle(cornerRadius: 16))
            .overlay(
                RoundedRectangle(cornerRadius: 16)
                    .stroke(Color.primary.opacity(0.08), lineWidth: 0.5)
            )
            
            if showToast {
                DownloadToast(isVisible: $showToast)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .zIndex(1)
                    .offset(y: 60)
            }
        }
    }
    
    // MARK: State machine
    
    private func handleTap() {
        switch downloadState {
        case .idle:    startConnecting()
        case .connecting: cancelConnecting()
        case .downloading: pauseDownload()
        case .paused:  resumeDownload()
        case .done:    break
        }
    }
    
    private func startConnecting() {
        withAnimation(.easeInOut(duration: 0.2)) {
            downloadState = .connecting
        }
        
        
        Task {
            let delay = Double.random(in: 1.5...3.5)
            try? await Task.sleep(for: .seconds(delay))
            
            await MainActor.run {
                guard downloadState == .connecting else { return }
                withAnimation(.easeInOut(duration: 0.2)) {
                    downloadState = .downloading
                }
                simulateProgress()
            }
        }
    }
    
    private func cancelConnecting() {
        withAnimation(.easeInOut(duration: 0.2)) {
            downloadState = .idle
            progress = 0
        }
    }
    
    
    private func startDownload() {
        downloadState = .connecting
        simulateProgress()
    }
    
    private func pauseDownload() {
        downloadState = .paused
    }
    
    private func resumeDownload() {
        downloadState = .downloading
        simulateProgress()
    }
    
    private func simulateProgress() {
        Task {
            while downloadState == .downloading && progress < 1.0 {
                try? await Task.sleep(for: .milliseconds(80))
                guard downloadState == .downloading else { break }
                let increment = Double.random(in: 0.006...0.018)
                await MainActor.run {
                    progress = min(progress + increment, 1.0)
                    if progress >= 1.0 { completeDownload() }
                }
            }
        }
    }
    
    private func completeDownload() {
        withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
            downloadState = .done
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.15) {
            withAnimation(.spring(response: 0.4, dampingFraction: 0.6)) {
                showToast = true
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            withAnimation(.easeIn(duration: 0.25)) {
                showToast = false
            }
        }
    }
    
    private func resetDemo() {
        withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) {
            downloadState = .idle
            progress = 0
            showToast = false
        }
    }
}

// MARK: - Download Button

struct DownloadButton: View {
    let state: DownloadState
    let progress: Double
    let onTap: () -> Void
    
    @State private var popScale: CGFloat = 1
    
    // MARK: Computed helpers (fixes type-checker timeout)
    
    private var arcTrimEnd: Double {
        state == .done ? 1.0 : progress
    }
    
    private var arcColor: Color {
        state == .done ? .green : .primary
    }
    
    private var borderColor: Color {
        state == .done ? Color.green.opacity(0.4) : Color.primary.opacity(0.2)
    }
    
    private var iconColor: Color {
        state == .done ? .green : .primary
    }
    
    private var iconName: String {
        switch state {
        case .idle:         return "arrow.down"
        case .connecting:   return "arrow.down"
        case .downloading:  return "pause.fill"
        case .paused:       return "play.fill"
        case .done:         return "checkmark"
        }
    }
    
    // MARK: Body
    
    var body: some View {
        ZStack {
            Circle()
                .stroke(Color.primary.opacity(0.1), lineWidth: 2.5)
            
            Circle()
                .trim(from: 0, to: arcTrimEnd)
                .stroke(arcColor, style: StrokeStyle(lineWidth: 2.5, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .animation(.linear(duration: 0.08), value: progress)
                .animation(.spring(response: 0.4), value: state == .done)
            
            if state == .connecting {
                Circle()
                    .trim(from: 0.0, to: 0.75)
                    .stroke(
                        Color.primary.opacity(0.55),
                        style: StrokeStyle(lineWidth: 2.5, lineCap: .round)
                    )
                    .frame(width: 52, height: 52)
                    .modifier(SpinModifier())
                    .transition(.opacity.animation(.easeInOut(duration: 0.2)))
            }
            
            Image(systemName: iconName)
                .font(.system(size: 20, weight: .regular))
                .foregroundStyle(iconColor)
                .contentTransition(.symbolEffect(.replace, options: .speed(1.5)))
        }
        .frame(width: 64, height: 64)
        .scaleEffect(popScale)
        .background(Color(.systemBackground), in: Circle())
        .overlay(Circle().stroke(borderColor, lineWidth: 2))
        .onTapGesture {
            guard state != .done else { return }
            onTap()
        }
        .onChange(of: state) { _, newState in
            if newState == .done { popAnimation() }
        }
    }
    
    // MARK: Helpers
    
    private func popAnimation() {
        withAnimation(.spring(response: 0.25, dampingFraction: 0.5)) {
            popScale = 1.12
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) {
                popScale = 1.0
            }
        }
    }
}

// MARK: - Spin Modifier

struct SpinModifier: ViewModifier {
    @State private var angle: Double = 0
    
    func body(content: Content) -> some View {
        content
            .rotationEffect(.degrees(angle))
            .onAppear {
                withAnimation(
                    .linear(duration: 0.9)
                    .repeatForever(autoreverses: false)
                ) {
                    angle = 360
                }
            }
    }
}

// MARK: - Toast Notification

struct DownloadToast: View {
    @Binding var isVisible: Bool
    
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(Color.green.opacity(0.15))
                    .frame(width: 36, height: 36)
                Image(systemName: "checkmark")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.green)
                    .symbolEffect(.bounce, value: isVisible)
            }
            
            VStack(alignment: .leading, spacing: 2) {
                Text("Download complete")
                    .font(.system(size: 14, weight: .medium))
                Text("Ep. 420 · ready to listen offline")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            
            Spacer()
            
            Button {
                withAnimation(.easeIn(duration: 0.22)) {
                    isVisible = false
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                    .padding(6)
                    .background(Color.primary.opacity(0.06), in: Circle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(.background, in: RoundedRectangle(cornerRadius: 16))
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.primary.opacity(0.1), lineWidth: 0.5)
        )
        .shadow(color: .black.opacity(0.06), radius: 12, y: 4)
    }
}

// MARK: - Waveform Icon

struct WaveformIcon: View {
    @State private var animate = false
    
    private let heights: [CGFloat] = [0.4, 1.0, 0.6, 0.9, 0.5]
    private let delays: [Double]   = [0.0, 0.15, 0.05, 0.20, 0.10]
    
    var body: some View {
        HStack(alignment: .center, spacing: 2) {
            ForEach(0..<5, id: \.self) { i in
                RoundedRectangle(cornerRadius: 2)
                    .fill(Color.green)
                    .frame(width: 3, height: 16)
                    .scaleEffect(
                        y: animate ? heights[i] : 0.35,
                        anchor: .center
                    )
                    .animation(
                        .easeInOut(duration: 0.6)
                        .repeatForever(autoreverses: true)
                        .delay(delays[i]),
                        value: animate
                    )
            }
        }
        .frame(width: 42, height: 42)
        .background(Color.green.opacity(0.1), in: Circle())
        .onAppear { animate = true }
    }
}

// MARK: - Preview

#Preview {
    MyButtonView()
        .padding()
}


struct MyButtonView: View {
    
    @State private var showButton = true
    @State private var isLoading = false
    
    var body: some View {
        VStack(spacing: 20) {
            
            if isLoading {
                ProgressView()
            }
            
            if showButton {
                Button("Reset demo") {
                    simulateServiceCall()
                }
                .font(.system(size: 13))
                .buttonStyle(.bordered)
                .transition(.scale.combined(with: .opacity))
            }
        }
        .animation(.easeInOut, value: showButton)
    }
    
    func simulateServiceCall() {
        
        defer {
            showButton = false
            isLoading = true
        }
          
        Task {
            try? await Task.sleep(nanoseconds: 2_000_000_000)
            
            let success = false
            
            await MainActor.run {
                withAnimation {
                    isLoading = false
                    
                    if !success {
                        showButton = true
                    }
                }
            }
        }
    }
}
