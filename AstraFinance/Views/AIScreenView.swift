import SwiftUI

struct AIScreenView: View {
    @StateObject private var viewModel = AIViewModel()
    @Namespace private var bottomID

    let userId: UUID

    @State private var hasConfigured = false

    var body: some View {
        VStack(spacing: 0) {
            insightsCarousel
                .padding(.top, 16)

            Divider()

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: 16) {
                        ForEach(viewModel.messages) { message in
                            messageBubble(for: message)
                                .padding(.horizontal, 16)
                        }

                        Color.clear
                            .frame(height: 1)
                            .id(bottomID)
                    }
                    .padding(.vertical, 16)
                }
                .background(Color(.systemGroupedBackground))
                .onChange(of: viewModel.messages.count) { _ in
                    scrollToBottom(proxy: proxy)
                }
                .onAppear {
                    scrollToBottom(proxy: proxy)
                }
            }

            Divider()

            inputBar
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(Material.ultraThin)
        }
        .navigationTitle("AI Assistant")
        .navigationBarTitleDisplayMode(.inline)
        .background(Color(.systemGroupedBackground).ignoresSafeArea())
        .alert(
            "Something went wrong",
            isPresented: Binding(
                get: { viewModel.errorMessage != nil },
                set: { if !$0 { viewModel.errorMessage = nil } }
            )
        ) {
            Button("OK", role: .cancel) { viewModel.errorMessage = nil }
        } message: {
            Text(viewModel.errorMessage ?? "")
        }
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        Task { await viewModel.regenerateInsights() }
                    } label: {
                        Label("Refresh insights", systemImage: "sparkles")
                    }

                    Button(role: .destructive) {
                        Task { await viewModel.clearConversation() }
                    } label: {
                        Label("Clear conversation", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .onAppear(perform: configureIfNeeded)
    }

    private func configureIfNeeded() {
        guard !hasConfigured else { return }
        viewModel.configure(userId: userId)
        hasConfigured = true
    }

    private func insightsBackground(_ hex: String) -> Color {
        Color(hex: hex) ?? Color.blue.opacity(0.2)
    }

    private var insightsCarousel: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 16) {
                ForEach(viewModel.insights) { insight in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Image(systemName: insight.icon)
                                .font(.title3)
                            Spacer()
                        }
                        Text(insight.title)
                            .font(.headline)
                        Text(insight.detail)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .lineLimit(3)
                    }
                    .padding()
                    .frame(width: 240, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(insightsBackground(insight.colorHex).opacity(0.18))
                    )
                }
            }
            .padding(.horizontal, 16)
        }
        .frame(height: viewModel.insights.isEmpty ? 0 : 160)
        .opacity(viewModel.insights.isEmpty ? 0 : 1)
        .animation(.easeInOut, value: viewModel.insights)
    }

    private func messageBubble(for message: AIMessage) -> some View {
        let isAssistant = message.role == .assistant

        return HStack {
            if isAssistant {
                avatar
            }

            VStack(alignment: isAssistant ? .leading : .trailing, spacing: 8) {
                Text(message.content)
                    .font(.body)
                    .foregroundStyle(isAssistant ? .primary : .white)
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(isAssistant ? Color(.secondarySystemBackground) : Color.accentColor)
                    )
            }
            .frame(maxWidth: 280, alignment: isAssistant ? .leading : .trailing)

            if !isAssistant {
                Spacer()
            } else {
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, alignment: isAssistant ? .leading : .trailing)
    }

    private var avatar: some View {
        Image(systemName: "sparkle.magnifyingglass")
            .font(.title3)
            .foregroundStyle(.white)
            .frame(width: 36, height: 36)
            .background(
                Circle()
                    .fill(Color.accentColor)
            )
    }

    private var inputBar: some View {
        HStack(spacing: 12) {
            TextField("Ask Astra for insights...", text: $viewModel.inputText, axis: .vertical)
                .lineLimit(1...4)
                .textInputAutocapitalization(.sentences)
                .disabled(viewModel.isLoading)
                .padding(12)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color(.secondarySystemBackground))
                )

            if viewModel.isLoading {
                ProgressView()
            }

            Button(action: sendMessage) {
                Image(systemName: "paperplane.fill")
                    .font(.title3)
                    .padding(12)
                    .background(
                        Circle()
                            .fill(viewModel.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isLoading ? Color.gray.opacity(0.3) : Color.accentColor)
                    )
                    .foregroundStyle(.white)
            }
            .disabled(viewModel.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || viewModel.isLoading)
        }
    }

    private func sendMessage() {
        Task { await viewModel.sendMessage() }
    }

    private func scrollToBottom(proxy: ScrollViewProxy) {
        withAnimation(.easeInOut) {
            proxy.scrollTo(bottomID, anchor: .bottom)
        }
    }
}

#Preview {
    NavigationStack {
        AIScreenView(userId: UUID())
    }
}

