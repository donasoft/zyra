import SwiftUI

struct EnergyRingView: View {
    let screenSize: CGSize
    let energy: Int
    let isSuperReady: Bool
    var onSuperTap: (() -> Void)?

    @State private var breathe = false
    @State private var superPulse = false
    @State private var numberPop: CGFloat = 1
    @State private var spinStart = Date()

    private var ringSize: CGSize {
        BattleCanvasLayout.energySize(
            screenWidth: screenSize.width,
            screenHeight: screenSize.height
        )
    }

    private var ringCenter: CGPoint {
        BattleCanvasLayout.energyCenter(
            screenWidth: screenSize.width,
            screenHeight: screenSize.height
        )
    }

    private var energyPercent: Double {
        min(1, max(0, Double(energy) / Double(PlayerState.maxEnergy)))
    }

    private var energyFontSize: CGFloat {
        ringSize.width * 0.30
    }

    var body: some View {
        ZStack {
            Button(action: { if isSuperReady { onSuperTap?() } }) {
                ZStack {
                    ambientGlow

                    baseRing

                    if energy > 0 {
                        fillRing
                        flowShimmer
                    }

                    energyNumber
                }
                .frame(width: ringSize.width, height: ringSize.height)
                .scaleEffect(ringScale)
            }
            .buttonStyle(.plain)
            .disabled(!isSuperReady)

            statusLabel
                .offset(y: statusLabelOffset)
        }
        .position(ringCenter)
        .onAppear {
            spinStart = Date()
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) {
                breathe = true
            }
            if isSuperReady {
                startSuperPulse()
            }
        }
        .onChange(of: isSuperReady) { ready in
            if ready {
                startSuperPulse()
            } else {
                superPulse = false
            }
        }
        .onChange(of: energy) { _ in
            withAnimation(.spring(response: 0.18, dampingFraction: 0.52)) {
                numberPop = isSuperReady ? 1.28 : 1.18
            }
            withAnimation(.spring(response: 0.16, dampingFraction: 0.68).delay(0.1)) {
                numberPop = 1
            }
        }
    }

    // MARK: - Layers

    @ViewBuilder
    private var ambientGlow: some View {
        if energy > 0 {
            Circle()
                .fill(
                    RadialGradient(
                        colors: [
                            Color.orange.opacity(breathe ? (isSuperReady ? 0.62 : 0.48) : 0.22),
                            .clear,
                        ],
                        center: .center,
                        startRadius: ringSize.width * 0.08,
                        endRadius: ringSize.width * 0.72
                    )
                )
                .frame(width: ringSize.width * 1.35, height: ringSize.height * 1.35)
                .blur(radius: isSuperReady ? 10 : 6)
        }
    }

    @ViewBuilder
    private var baseRing: some View {
        Image("ui_energy_ring")
            .resizable()
            .scaledToFit()
            .opacity(isSuperReady ? (superPulse ? 1 : 0.88) : 1)
            .shadow(color: isSuperReady ? Color.orange.opacity(0.65) : .clear, radius: isSuperReady ? 14 : 0, y: 2)
            .scaleEffect(breathe ? 1.025 : 0.985)
    }

    @ViewBuilder
    private var fillRing: some View {
        TimelineView(.animation(minimumInterval: 1 / 30)) { timeline in
            let elapsed = timeline.date.timeIntervalSince(spinStart)
            let spinSpeed = isSuperReady ? 95.0 : 42.0
            let spin = elapsed * spinSpeed

            Image("ui_energy_ring_orange")
                .resizable()
                .scaledToFit()
                .mask(energyArcMask)
                .rotationEffect(.degrees(spin * 0.15))
                .opacity(isSuperReady ? (superPulse ? 1 : 0.82) : (0.88 + (breathe ? 0.12 : 0)))
                .shadow(color: Color.orange.opacity(0.75), radius: isSuperReady ? 10 : 6)
        }
    }

    @ViewBuilder
    private var flowShimmer: some View {
        TimelineView(.animation(minimumInterval: 1 / 30)) { timeline in
            let elapsed = timeline.date.timeIntervalSince(spinStart)
            let spinSpeed = isSuperReady ? 140.0 : 55.0

            Circle()
                .strokeBorder(
                    AngularGradient(
                        gradient: Gradient(stops: [
                            .init(color: .clear, location: 0),
                            .init(color: Color(red: 1, green: 0.92, blue: 0.45).opacity(0.9), location: 0.08),
                            .init(color: .clear, location: 0.18),
                            .init(color: .clear, location: 1),
                        ]),
                        center: .center
                    ),
                    lineWidth: ringSize.width * 0.11
                )
                .frame(width: ringSize.width * 0.82, height: ringSize.height * 0.82)
                .rotationEffect(.degrees(elapsed * spinSpeed - 90))
                .opacity(isSuperReady ? 0.95 : 0.55)
                .blendMode(.plusLighter)
                .mask(energyArcMask)
        }
    }

    private var energyArcMask: some View {
        Circle()
            .trim(from: 0, to: max(0.02, energyPercent))
            .stroke(
                Color.white,
                style: StrokeStyle(
                    lineWidth: ringSize.width * 0.55,
                    lineCap: .round
                )
            )
            .rotationEffect(.degrees(-90))
            .frame(width: ringSize.width * 0.86, height: ringSize.height * 0.86)
    }

    @ViewBuilder
    private var energyNumber: some View {
        if isSuperReady {
            ZyraCartoonStrokeText(
                text: "\(energy)",
                fontSize: energyFontSize,
                fill: LinearGradient(
                    colors: [
                        Color(red: 1, green: 0.96, blue: 0.55),
                        Color(red: 1, green: 0.55, blue: 0.05),
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .scaleEffect(numberPop)
            .shadow(color: .orange.opacity(0.8), radius: 8, y: 2)
        } else {
            Text("\(energy)")
                .font(.system(size: energyFontSize, weight: .black, design: .rounded))
                .foregroundStyle(
                    LinearGradient(
                        colors: energy > 0
                            ? [
                                Color(red: 1, green: 0.92, blue: 0.55),
                                Color(red: 1, green: 0.55, blue: 0.08),
                            ]
                            : [
                                Color(red: 0.85, green: 0.88, blue: 0.92),
                                Color(red: 0.55, green: 0.58, blue: 0.62),
                            ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .scaleEffect(numberPop)
                .zyraGlow(energy > 0 ? .orange : .gray, radius: energy > 0 ? 8 : 3)
        }
    }

    private var statusLabelOffset: CGFloat {
        isSuperReady ? ringSize.height * 0.62 : ringSize.height * 0.66
    }

    private var chargingStatusFontSize: CGFloat {
        16 + BattleCanvasLayout.realDeviceEnergyStatusFontDelta
    }

    private var superStatusFontSize: CGFloat {
        ringSize.width * 0.19 + BattleCanvasLayout.realDeviceEnergyStatusFontDelta
    }

    private var superLabelFill: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 1, green: 0.96, blue: 0.55),
                Color(red: 1, green: 0.62, blue: 0.05),
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    @ViewBuilder
    private var statusLabel: some View {
        if isSuperReady {
            ZyraCartoonStrokeText(
                text: "释放超必杀！！",
                fontSize: superStatusFontSize,
                fill: superLabelFill
            )
            .scaleEffect(superPulse ? 1.08 : 0.96)
            .shadow(color: Color.orange.opacity(0.75), radius: 10, y: 3)
        } else {
            Text("能量积蓄中")
                .font(.system(size: chargingStatusFontSize, weight: .heavy))
                .foregroundColor(energy > 0 ? Color.orange.opacity(0.95) : .white.opacity(0.85))
                .shadow(color: energy > 0 ? Color.orange.opacity(0.45) : .clear, radius: 6, y: 1)
        }
    }

    private var ringScale: CGFloat {
        if isSuperReady {
            return superPulse ? 1.12 : 1.05
        }
        if energy > 0 {
            return breathe ? 1.03 : 1.0
        }
        return 1.0
    }

    private func startSuperPulse() {
        withAnimation(.easeInOut(duration: 0.42).repeatForever(autoreverses: true)) {
            superPulse = true
        }
    }
}
