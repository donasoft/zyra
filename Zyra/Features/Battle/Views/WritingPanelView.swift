import SwiftUI

/// 写字面板底图（置于 GameCanvas 之下，不遮挡角色/能量环）
struct WritingPanelBackgroundView: View {
    let screenSize: CGSize

    private var panelSize: CGSize {
        BattleCanvasLayout.writingPanelSize(forScreenWidth: screenSize.width)
    }

    private var panelCenter: CGPoint {
        BattleCanvasLayout.writingPanelCenter(
            screenWidth: screenSize.width,
            screenHeight: screenSize.height
        )
    }

    var body: some View {
        Image("battle_bg_writing_panel")
            .resizable()
            .scaledToFill()
            .frame(width: panelSize.width, height: panelSize.height)
            .clipped()
            .position(panelCenter)
            .allowsHitTesting(false)
    }
}

/// 示范字、书写区、提交按钮（置于 GameCanvas 之上）
struct WritingPanelControlsView: View {
    @ObservedObject var viewModel: BattleViewModel
    let screenSize: CGSize

    private var tianZiWritingGridFrame: CGRect {
        BattleCanvasLayout.writingTianZiGridFrame(
            screenWidth: screenSize.width,
            screenHeight: screenSize.height
        )
    }

    private var canvasDrawingSize: CGSize {
        tianZiWritingGridFrame.size
    }

    private var ghostCharFrame: CGRect {
        BattleCanvasLayout.writingGhostCharFrame(
            screenWidth: screenSize.width,
            screenHeight: screenSize.height
        )
    }

    private var tianZiGridSide: CGFloat {
        BattleCanvasLayout.writingLeftColumnWidth(forScreenWidth: screenSize.width) * 0.70
    }

    private var tianZiGridCenter: CGPoint {
        CGPoint(
            x: ghostCharFrame.midX + ghostCharFrame.width * 0.03 - 10 + 5,
            y: ghostCharFrame.maxY - tianZiGridSide * 0.5 - ghostCharFrame.height * 0.04 + 20
        )
    }

    private var ghostFontSize: CGFloat {
        tianZiGridSide * 0.62
    }

    var body: some View {
        ZStack {
            ghostReferenceCell
                .position(x: tianZiGridCenter.x, y: tianZiGridCenter.y)

            if viewModel.easyMode {
                EasyModeTemplateStrokesView(
                    character: viewModel.currentCharacter,
                    gridSize: canvasDrawingSize
                )
                .frame(width: canvasDrawingSize.width, height: canvasDrawingSize.height)
                .position(x: tianZiWritingGridFrame.midX, y: tianZiWritingGridFrame.midY)
                .allowsHitTesting(false)
            }

            PencilCanvasView(
                handle: viewModel.pencilCanvasHandle,
                clearGeneration: viewModel.writingClearGeneration
            )
            .id(viewModel.writingCanvasSessionID)
            .frame(width: canvasDrawingSize.width, height: canvasDrawingSize.height)
            .position(x: tianZiWritingGridFrame.midX, y: tianZiWritingGridFrame.midY)

            tianZiWritingGuide
                .position(x: tianZiWritingGridFrame.midX, y: tianZiWritingGridFrame.midY)

            if viewModel.isGoldenWord {
                goldenWordFrame
                    .position(x: tianZiWritingGridFrame.midX, y: tianZiWritingGridFrame.midY)
                goldenWordBanner
                    .position(
                        x: tianZiWritingGridFrame.midX,
                        y: tianZiWritingGridFrame.minY - max(14, canvasDrawingSize.height * 0.08)
                    )
            }

            submitButton
                .position(submitButtonCenter)
                .zIndex(10)

            writingActionLinksColumn
                .position(writingActionLinksCenter)
                .zIndex(20)
        }
        .frame(width: screenSize.width, height: screenSize.height)
        .onAppear {
            viewModel.updateCanvasSize(canvasDrawingSize)
            viewModel.pencilCanvasHandle.onStrokeCompleted = {
                AudioManager.shared.playSFX(.strokeDing)
            }
        }
        .onChange(of: screenSize) { _ in
            viewModel.updateCanvasSize(canvasDrawingSize)
        }
        .onChange(of: viewModel.currentCharacter) { _ in
            viewModel.updateCanvasSize(canvasDrawingSize)
        }
        .sheet(isPresented: $viewModel.showWritingHistory) {
            WritingHistorySheetView(
                records: viewModel.writingSubmissionHistory,
                onDismiss: { viewModel.showWritingHistory = false }
            )
        }
    }

    /// 居中书写区：灰色虚线外框 + 十字虚线（无白底）
    private var tianZiWritingGuide: some View {
        WritingTianZiGuideView(size: canvasDrawingSize)
    }

    private var goldenWordFrame: some View {
        RoundedRectangle(cornerRadius: 6, style: .continuous)
            .strokeBorder(
                LinearGradient(
                    colors: [.yellow, .orange, .yellow],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                lineWidth: max(2.5, canvasDrawingSize.width * 0.018)
            )
            .frame(width: canvasDrawingSize.width + 6, height: canvasDrawingSize.height + 6)
            .allowsHitTesting(false)
    }

    private var goldenWordBanner: some View {
        Text("双倍伤害！")
            .font(.system(size: max(13, canvasDrawingSize.width * 0.08), weight: .bold))
            .foregroundColor(.yellow)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(
                Capsule()
                    .fill(Color.black.opacity(0.55))
            )
            .allowsHitTesting(false)
    }

    private var ghostReferenceCell: some View {
        ZStack {
            TianZiGridView(side: tianZiGridSide, lineWidth: max(1.5, tianZiGridSide * 0.012))

            Text(viewModel.currentCharacter)
                .font(Font(ZyraFontLoader.writingGhostUIFont(size: ghostFontSize)))
                .foregroundColor(.white.opacity(0.62))
                .shadow(color: .black.opacity(0.55), radius: 3, y: 1)
                .frame(width: tianZiGridSide, height: tianZiGridSide)
                .multilineTextAlignment(.center)
        }
        .frame(width: tianZiGridSide, height: tianZiGridSide)
        .allowsHitTesting(false)
    }

    private var clearLinkHeight: CGFloat {
        max(28, min(canvasDrawingSize.width, canvasDrawingSize.height) * 0.14)
    }

    /// 田字格右侧链接列：左缘贴格线外沿
    private var writingActionLinksLeadingX: CGFloat {
        let grid = tianZiWritingGridFrame
        return grid.maxX + max(6, clearLinkHeight * 0.12)
    }

    /// 链接列整体定位（VStack 左对齐，「换一个字」与「清除」左缘对齐）
    private var writingActionLinksCenter: CGPoint {
        let fontSize = max(13, clearLinkHeight * 0.46)
        let columnWidth = fontSize * 4.6 + 20
        let rowHeight = clearLinkHeight
        let spacing = max(4, clearLinkHeight * 0.08)

        let grid = tianZiWritingGridFrame
        let gap = max(6, clearLinkHeight * 0.12)
        let bottomRowCenterY = grid.maxY + gap - clearLinkHeight * 0.35

        let rowCount: CGFloat = 4
        let columnHeight = rowHeight * rowCount + spacing * (rowCount - 1)

        return CGPoint(
            x: writingActionLinksLeadingX + columnWidth / 2,
            y: bottomRowCenterY - (columnHeight - rowHeight) / 2 - clearLinkHeight * 0.5
        )
    }

    private var writingActionLinksColumn: some View {
        VStack(alignment: .leading, spacing: max(4, clearLinkHeight * 0.08)) {
            easyModeButton
            writingHistoryButton
            changeCharacterButton
            clearWritingButton
        }
        .fixedSize(horizontal: true, vertical: true)
    }

    private func writingActionButton(
        title: String,
        disabledWhenLocked: Bool = true,
        action: @escaping () -> Void
    ) -> some View {
        let isDisabled = disabledWhenLocked && viewModel.inputLocked
        return Button(action: action) {
            Text(title)
                .font(.system(size: max(13, clearLinkHeight * 0.46), weight: .medium))
                .foregroundColor(Color(white: 0.42))
                .underline(color: Color(white: 0.42).opacity(0.85))
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.45 : 1)
    }

    private var easyModeButton: some View {
        Button(action: {
            viewModel.easyMode.toggle()
            AudioManager.shared.playSFX(.button, volume: 0.4)
        }) {
            Text(viewModel.easyMode ? "简易模式 ✓" : "简易模式")
                .font(.system(size: max(13, clearLinkHeight * 0.46), weight: .medium))
                .foregroundColor(viewModel.easyMode
                    ? Color.orange.opacity(0.85)
                    : Color(white: 0.42))
                .underline(color: (viewModel.easyMode
                    ? Color.orange : Color(white: 0.42)).opacity(0.85))
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .contentShape(Rectangle())
        }
        .buttonStyle(PlainButtonStyle())
        .accessibilityLabel("简易模式")
    }

    private var writingHistoryButton: some View {
        writingActionButton(title: "历史记录", disabledWhenLocked: false) {
            viewModel.openWritingHistory()
        }
        .accessibilityLabel("历史记录")
    }

    private var changeCharacterButton: some View {
        writingActionButton(title: "换一个字") {
            viewModel.changeCharacter()
        }
        .accessibilityLabel("换一个字")
    }

    private var clearWritingButton: some View {
        writingActionButton(title: "清除") {
            AudioManager.shared.playSFX(.button, volume: 0.45)
            viewModel.clearWriting()
        }
        .accessibilityLabel("清除")
    }

    private var submitButtonCenter: CGPoint {
        CGPoint(
            x: screenSize.width / 2,
            y: BattleCanvasLayout.writingPanelVisibleTopY(
                screenWidth: screenSize.width,
                screenHeight: screenSize.height
            ) + BattleCanvasLayout.writingSubmitButtonTopInset
                - BattleCanvasLayout.writingSubmitButtonHeight
                + BattleCanvasLayout.writingSubmitButtonDownOffset
        )
    }

    private var submitButton: some View {
        Button(action: {
            AudioManager.shared.ensurePlaybackActive()
            viewModel.submitWriting()
        }) {
            ZStack {
                Image("fx_fire_button_frame")
                    .resizable()
                    .scaledToFit()
                    .frame(
                        width: 136,
                        height: BattleCanvasLayout.writingSubmitButtonHeight
                    )
                    .shadow(color: .orange.opacity(0.55), radius: 8, y: 3)

                Text("提 交")
                    .font(.system(size: 20, weight: .black))
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.55), radius: 2, y: 1)
                    .offset(y: -1)
            }
        }
        .disabled(viewModel.inputLocked)
        .opacity(viewModel.inputLocked ? 0.55 : 1)
        .scaleEffect(viewModel.inputLocked ? 0.96 : 1)
        .animation(.easeOut(duration: 0.15), value: viewModel.inputLocked)
    }
}

/// 左侧示范字田字格（虚线参照）
private struct TianZiGridView: View {
    let side: CGFloat
    var lineColor: Color = .white.opacity(0.38)
    var lineWidth: CGFloat = 1.5
    private var dash: [CGFloat] {
        let segment = max(6, side * 0.028)
        return [segment, segment * 0.75]
    }

    var body: some View {
        Canvas { context, size in
            let rect = CGRect(origin: .zero, size: size)
            var stroke = StrokeStyle(lineWidth: lineWidth, dash: dash)
            stroke.lineCap = .round

            context.stroke(Path(rect), with: .color(lineColor), style: stroke)

            var crossH = Path()
            crossH.move(to: CGPoint(x: 0, y: size.height / 2))
            crossH.addLine(to: CGPoint(x: size.width, y: size.height / 2))
            context.stroke(crossH, with: .color(lineColor), style: stroke)

            var crossV = Path()
            crossV.move(to: CGPoint(x: size.width / 2, y: 0))
            crossV.addLine(to: CGPoint(x: size.width / 2, y: size.height))
            context.stroke(crossV, with: .color(lineColor), style: stroke)
        }
        .frame(width: side, height: side)
        .allowsHitTesting(false)
    }
}

/// 居中田字格虚线 overlay（透明底：外框虚线 + 十字虚线，叠在笔迹之上）
private struct WritingTianZiGuideView: View {
    let size: CGSize

    private var lineWidth: CGFloat {
        max(1.5, min(size.width, size.height) * 0.012)
    }

    private var borderLineWidth: CGFloat {
        max(2, min(size.width, size.height) * 0.014)
    }

    private var dash: [CGFloat] {
        let segment = max(5, min(size.width, size.height) * 0.026)
        return [segment, segment * 0.72]
    }

    var body: some View {
        Canvas { context, canvasSize in
            var stroke = StrokeStyle(lineWidth: lineWidth, dash: dash)
            stroke.lineCap = .round
            let lineColor = Color.gray.opacity(0.42)

            var crossH = Path()
            crossH.move(to: CGPoint(x: 0, y: canvasSize.height / 2))
            crossH.addLine(to: CGPoint(x: canvasSize.width, y: canvasSize.height / 2))
            context.stroke(crossH, with: .color(lineColor), style: stroke)

            var crossV = Path()
            crossV.move(to: CGPoint(x: canvasSize.width / 2, y: 0))
            crossV.addLine(to: CGPoint(x: canvasSize.width / 2, y: canvasSize.height))
            context.stroke(crossV, with: .color(lineColor), style: stroke)
        }
        .overlay(
            Rectangle()
                .stroke(
                    Color.gray.opacity(0.52),
                    style: StrokeStyle(lineWidth: borderLineWidth, lineCap: .round, dash: dash)
                )
        )
        .frame(width: size.width, height: size.height)
        .allowsHitTesting(false)
    }
}

/// 简易模式：在田字格中渲染字模虚线笔画供临摹
private struct EasyModeTemplateStrokesView: View {
    let character: String
    let gridSize: CGSize

    private var strokeDash: [CGFloat] {
        let segment = max(5, min(gridSize.width, gridSize.height) * 0.03)
        return [segment, segment * 0.65]
    }

    private var lineWidth: CGFloat {
        max(2.5, min(gridSize.width, gridSize.height) * 0.013)
    }

    var body: some View {
        Canvas { context, size in
            guard size.width > 0, size.height > 0,
                  let prepared = CharacterTemplateStore.shared.prepared(for: character) else { return }

            // 与 JudgeEngine 同一套 resampledStrokes + 正方形映射
            let strokes = prepared.resampledStrokes

            var style = StrokeStyle(lineWidth: lineWidth, dash: strokeDash)
            style.lineCap = .round
            style.lineJoin = .round

            let color = Color.white.opacity(0.45)

            for stroke in strokes {
                let canvasPoints = GeometryNormalize.mapInkNormalizedToSquareCanvas(
                    points: stroke,
                    in: size
                )
                var path = Path()
                for (i, mapped) in canvasPoints.enumerated() {
                    if i == 0 {
                        path.move(to: mapped)
                    } else {
                        path.addLine(to: mapped)
                    }
                }
                context.stroke(path, with: .color(color), style: style)
            }
        }
        .frame(width: gridSize.width, height: gridSize.height)
    }
}
