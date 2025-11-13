import SwiftUI

enum ToastStyle {
    case success
    case warning
    case error
    case info

    var iconName: String {
        switch self {
        case .success: return "checkmark.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .error: return "xmark.octagon.fill"
        case .info: return "info.circle.fill"
        }
    }

    var tint: Color {
        switch self {
        case .success: return .green
        case .warning: return .orange
        case .error: return .red
        case .info: return .blue
        }
    }
}

struct ToastItem: Identifiable, Equatable {
    let id = UUID()
    let title: String
    let message: String
    let style: ToastStyle
}

final class ToastManager: ObservableObject {
    @Published var toast: ToastItem?
    private var hideTask: Task<Void, Never>?

    func show(_ toast: ToastItem, duration: TimeInterval = 3.0) {
        hideTask?.cancel()
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            self.toast = toast
        }

        hideTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(duration * 1_000_000_000))
            await MainActor.run {
                withAnimation(.easeInOut(duration: 0.2)) {
                    self?.toast = nil
                }
            }
        }
    }

    func hide() {
        hideTask?.cancel()
        withAnimation(.easeInOut(duration: 0.2)) {
            toast = nil
        }
    }
}

private struct ToastModifier: ViewModifier {
    @ObservedObject var manager: ToastManager

    func body(content: Content) -> some View {
        ZStack(alignment: .top) {
            content

            if let toast = manager.toast {
                ToastView(toast: toast)
                    .transition(
                        .move(edge: .top)
                        .combined(with: .opacity)
                    )
                    .padding(.horizontal, 16)
                    .padding(.top, 24)
                    .onTapGesture {
                        manager.hide()
                    }
            }
        }
    }
}

private struct ToastView: View {
    let toast: ToastItem

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: toast.style.iconName)
                .font(.title3)
                .foregroundStyle(toast.style.tint)

            VStack(alignment: .leading, spacing: 4) {
                Text(toast.title)
                    .font(.headline)
                Text(toast.message)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 8)
        }
        .padding()
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .shadow(color: Color.black.opacity(0.08), radius: 12, x: 0, y: 4)
    }
}

extension View {
    func toast(manager: ToastManager) -> some View {
        modifier(ToastModifier(manager: manager))
    }
}

