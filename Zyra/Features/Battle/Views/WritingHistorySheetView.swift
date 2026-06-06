import SwiftUI
import UIKit

struct WritingHistorySheetView: View {
    let records: [WritingSubmissionRecord]
    let onDismiss: () -> Void

    @State private var copiedToast: String?

    private static let timeFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm:ss"
        return formatter
    }()

    var body: some View {
        NavigationView {
            Group {
                if records.isEmpty {
                    VStack(spacing: 12) {
                        Text("暂无提交记录")
                            .font(.system(size: 16, weight: .medium))
                            .foregroundColor(.secondary)
                        Text("提交书写后会在此显示判字结果")
                            .font(.system(size: 14))
                            .foregroundColor(.secondary.opacity(0.85))
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(records) { record in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack(alignment: .firstTextBaseline, spacing: 10) {
                                Text(record.character)
                                    .font(.system(size: 28, weight: .bold))
                                    .frame(minWidth: 36, alignment: .leading)

                                Text(record.grade.debugLabel)
                                    .font(.system(size: 13, weight: .bold))
                                    .foregroundColor(gradeColor(record.grade))
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(gradeColor(record.grade).opacity(0.14))
                                    .cornerRadius(6)

                                Spacer()

                                Text(Self.timeFormatter.string(from: record.timestamp))
                                    .font(.system(size: 12, weight: .medium, design: .monospaced))
                                    .foregroundColor(.secondary)
                            }

                            Text(record.summaryLine)
                                .font(.system(size: 13))
                                .foregroundColor(.primary)

                            if !record.reason.isEmpty {
                                HStack(alignment: .top, spacing: 4) {
                                    Text("原因：")
                                        .font(.system(size: 13, weight: .semibold))
                                        .foregroundColor(record.grade == .miss
                                            ? Color(red: 0.88, green: 0.28, blue: 0.24)
                                            : Color(red: 0.2, green: 0.55, blue: 0.35))
                                    Text(record.reason)
                                        .font(.system(size: 13))
                                        .foregroundColor(.primary)
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }

                            if !record.detail.isEmpty {
                                Text(record.detail)
                                    .font(.system(size: 12))
                                    .foregroundColor(.secondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }

                            if !record.judgeDebug.isEmpty {
                                DisclosureGroup(isExpanded: .constant(record.grade == .miss)) {
                                    Text(record.judgeDebug)
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundColor(.primary.opacity(0.88))
                                        .fixedSize(horizontal: false, vertical: true)
                                        .padding(.top, 4)
                                } label: {
                                    Text("判字分解")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(.secondary)
                                }
                            }

                            if !record.coordinates.isEmpty {
                                DisclosureGroup {
                                    Text(record.coordinates)
                                        .font(.system(size: 11, design: .monospaced))
                                        .foregroundColor(Color.secondary.opacity(0.95))
                                        .fixedSize(horizontal: false, vertical: true)
                                        .padding(.top, 4)
                                } label: {
                                    Text("坐标校准")
                                        .font(.system(size: 12, weight: .semibold))
                                        .foregroundColor(.secondary)
                                }
                            }

                            Button {
                                copyToPasteboard(record.exportText)
                                copiedToast = "已复制「\(record.character)」记录"
                            } label: {
                                Text("复制本条")
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundColor(Color(red: 0.2, green: 0.55, blue: 0.95))
                            }
                            .buttonStyle(.plain)
                            .padding(.top, 2)
                        }
                        .padding(.vertical, 4)
                    }
                    .listStyle(.plain)
                }
            }
            .navigationTitle("书写历史")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    if !records.isEmpty {
                        Button("复制全部") {
                            let text = records.map(\.exportText).joined(separator: "\n\n———\n\n")
                            copyToPasteboard(text)
                            copiedToast = "已复制全部 \(records.count) 条"
                        }
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("关闭") { onDismiss() }
                }
            }
            .overlay(alignment: .bottom) {
                if let copiedToast {
                    Text(copiedToast)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(Color.black.opacity(0.72))
                        .cornerRadius(8)
                        .padding(.bottom, 16)
                        .transition(.opacity)
                        .onAppear {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                                withAnimation { self.copiedToast = nil }
                            }
                        }
                }
            }
        }
        .navigationViewStyle(.stack)
    }

    private func copyToPasteboard(_ text: String) {
        UIPasteboard.general.string = text
    }

    private func gradeColor(_ grade: Grade) -> Color {
        switch grade {
        case .perfect: return Color(red: 0.95, green: 0.62, blue: 0.1)
        case .great: return Color(red: 0.2, green: 0.55, blue: 0.95)
        case .miss: return Color(red: 0.88, green: 0.28, blue: 0.24)
        }
    }
}
