import SwiftUI

struct StudySettingsPanelView: View {
    @ObservedObject var store: StudySettingsStore
    var dismissAction: (() -> Void)?

    private let cardCornerRadius: CGFloat = 14
    private let gradeNames = ["一", "二", "三", "四", "五", "六"]

    var body: some View {
        VStack(spacing: 0) {
            titleBar
            poolModeCards
                .padding(.top, 18)

            if store.settings.poolMode == .curriculum {
                curriculumSection
                    .padding(.top, 20)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }

            statusBar
                .padding(.top, 18)
        }
        .padding(22)
        .background(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(.ultraThinMaterial)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .strokeBorder(Color.white.opacity(0.12), lineWidth: 1)
        )
        .animation(.easeInOut(duration: 0.22), value: store.settings.poolMode)
    }

    // MARK: - Title

    private var titleBar: some View {
        HStack(spacing: 0) {
            Text("字库设置")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white)
            Spacer()
            Button(action: { dismissAction?() }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 22))
                    .foregroundColor(.white.opacity(0.5))
            }
            .buttonStyle(PlainButtonStyle())
        }
    }

    // MARK: - Pool Mode Cards

    private var poolModeCards: some View {
        HStack(spacing: 14) {
            poolCard(
                mode: .all,
                icon: "books.vertical.fill",
                title: "全部字库",
                subtitle: "1300+ 汉字"
            )
            poolCard(
                mode: .curriculum,
                icon: "book.closed.fill",
                title: "教材生字",
                subtitle: "统编版同步"
            )
        }
    }

    private func poolCard(mode: CharacterPoolMode, icon: String, title: String, subtitle: String) -> some View {
        let isSelected = store.settings.poolMode == mode

        return Button(action: { store.settings.poolMode = mode }) {
            VStack(spacing: 10) {
                Image(systemName: icon)
                    .font(.system(size: 28))
                    .foregroundColor(isSelected ? .orange : .white.opacity(0.55))
                    .frame(width: 36, height: 32)
                VStack(spacing: 4) {
                    Text(title)
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(isSelected ? .white : .white.opacity(0.65))
                    Text(subtitle)
                        .font(.system(size: 12, weight: .regular))
                        .foregroundColor(.white.opacity(0.45))
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 20)
            .background(
                RoundedRectangle(cornerRadius: cardCornerRadius, style: .continuous)
                    .fill(isSelected ? Color.orange.opacity(0.18) : Color.white.opacity(0.06))
            )
            .overlay(
                RoundedRectangle(cornerRadius: cardCornerRadius, style: .continuous)
                    .strokeBorder(
                        isSelected ? Color.orange.opacity(0.55) : Color.white.opacity(0.08),
                        lineWidth: isSelected ? 2 : 1
                    )
            )
        }
        .buttonStyle(PlainButtonStyle())
    }

    // MARK: - Curriculum Section

    private var curriculumSection: some View {
        VStack(spacing: 16) {
            gradeSelector
            semesterAndListRow
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: cardCornerRadius, style: .continuous)
                .fill(Color.white.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: cardCornerRadius, style: .continuous)
                .strokeBorder(Color.white.opacity(0.08), lineWidth: 1)
        )
    }

    // MARK: Grade Selector

    private var gradeSelector: some View {
        VStack(spacing: 10) {
            sectionLabel("年级")
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(Array(StudySettings.gradeRange), id: \.self) { grade in
                        gradePill(grade: grade, label: "\(gradeNames[grade - 1])年级")
                    }
                }
            }
        }
    }

    private func gradePill(grade: Int, label: String) -> some View {
        let isSelected = store.settings.grade == grade

        return Button(action: { store.settings.grade = grade }) {
            Text(label)
                .font(.system(size: 13, weight: isSelected ? .semibold : .regular))
                .foregroundColor(isSelected ? .white : .white.opacity(0.6))
                .lineLimit(1)
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    Capsule(style: .continuous)
                        .fill(isSelected ? Color.orange.opacity(0.35) : Color.white.opacity(0.08))
                )
                .overlay(
                    Capsule(style: .continuous)
                        .strokeBorder(
                            isSelected ? Color.orange.opacity(0.5) : Color.clear,
                            lineWidth: 1
                        )
                )
        }
        .buttonStyle(PlainButtonStyle())
    }

    // MARK: Semester + List Type

    private var semesterAndListRow: some View {
        HStack(spacing: 24) {
            VStack(spacing: 10) {
                sectionLabel("册别")
                segmentControl(
                    options: ["上册", "下册"],
                    selection: Binding(
                        get: { store.settings.semester == 1 ? 0 : 1 },
                        set: { store.settings.semester = $0 == 0 ? 1 : 2 }
                    )
                )
            }

            VStack(spacing: 10) {
                sectionLabel("字表")
                segmentControl(
                    options: ["写字表", "识字表"],
                    selection: Binding(
                        get: { store.settings.listType == .writing ? 0 : 1 },
                        set: { store.settings.listType = $0 == 0 ? .writing : .recognition }
                    )
                )
            }
        }
    }

    private func segmentControl(options: [String], selection: Binding<Int>) -> some View {
        HStack(spacing: 2) {
            ForEach(Array(options.enumerated()), id: \.offset) { index, label in
                Button(action: { selection.wrappedValue = index }) {
                    Text(label)
                        .font(.system(size: 13, weight: selection.wrappedValue == index ? .semibold : .regular))
                        .foregroundColor(selection.wrappedValue == index ? .white : .white.opacity(0.5))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .fill(selection.wrappedValue == index ? Color.white.opacity(0.15) : Color.clear)
                        )
                }
                .buttonStyle(PlainButtonStyle())
            }
        }
        .padding(3)
        .background(
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(Color.white.opacity(0.06))
        )
    }

    // MARK: - Status Bar

    private var statusBar: some View {
        let count = store.playableCountSummary()

        return HStack(spacing: 0) {
            Image(systemName: store.canStartBattle ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
                .font(.system(size: 14))
                .foregroundColor(store.canStartBattle ? .green : .orange)
            Text("可练 ")
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(.white.opacity(0.7))
                .padding(.leading, 6)
            Text("\(count.available)")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(.white)
            Text(" / \(count.total) 字")
                .font(.system(size: 14, weight: .regular))
                .foregroundColor(.white.opacity(0.5))

            Spacer()

            if !store.canStartBattle {
                Text("当前字表暂无可练单字")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(.orange.opacity(0.9))
            }
        }
        .padding(.horizontal, 6)
    }

    // MARK: - Helpers

    private func sectionLabel(_ text: String) -> some View {
        HStack(spacing: 0) {
            Text(text)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(.white.opacity(0.45))
            Spacer()
        }
    }
}
