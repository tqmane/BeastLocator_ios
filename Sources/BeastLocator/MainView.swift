import SwiftUI
import BeastLocatorShared

struct RootView: View {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var model = AppModel()

    var body: some View {
        NavigationStack {
            MainScreen(model: model)
                .navigationBarTitleDisplayMode(.inline)
                .toolbar(.hidden, for: .navigationBar)
        }
        .task {
            model.onLaunch(initialScenePhase: scenePhase)
        }
        .onChange(of: scenePhase) { newValue in
            model.handleScenePhase(newValue)
        }
        .fullScreenCover(isPresented: $model.isWelcomePresented) {
            WelcomeScreen(model: model)
        }
        .alert(
            model.activeAlert?.title ?? "",
            isPresented: Binding(
                get: { model.activeAlert != nil },
                set: { if !$0 { model.activeAlert = nil } }
            ),
            presenting: model.activeAlert
        ) { alert in
            if let secondaryTitle = alert.secondaryTitle {
                Button(secondaryTitle, role: .cancel) {
                    let action = alert.secondaryAction
                    model.activeAlert = nil
                    action?()
                }
            }
            Button(alert.primaryTitle) {
                let action = alert.primaryAction
                model.activeAlert = nil
                action()
            }
        } message: { alert in
            Text(alert.message)
        }
        .overlay(alignment: .bottom) {
            if let message = model.toastMessage {
                ToastView(message: message)
                    .padding(.horizontal, 20)
                    .padding(.bottom, 16)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .animation(.easeInOut(duration: 0.25), value: model.toastMessage)
    }
}

struct MainScreen: View {
    @ObservedObject var model: AppModel
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack(alignment: .topTrailing) {
            AppTheme.backgroundGradient(for: colorScheme)
                .ignoresSafeArea()

            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    if model.showMaskButton {
                        Button(action: model.togglePrivacyMask) {
                            IconCircleButton(systemName: model.manualDistanceMaskEnabled ? "eye" : "eye.slash")
                        }
                        .buttonStyle(.plain)
                    }

                    NavigationLink {
                        SettingsScreen(model: model)
                    } label: {
                        IconCircleButton(systemName: "gearshape.fill")
                    }
                    .buttonStyle(.plain)
                }
                .padding(.top, 16)
                .padding(.trailing, 16)
                .frame(maxWidth: .infinity, alignment: .trailing)

                Spacer(minLength: 0)

                if model.destinationAnswered {
                    VStack(spacing: 0) {
                        Text(model.arrivalTitle)
                            .font(.system(size: 44, weight: .bold))
                            .foregroundStyle(AppTheme.onSurface(for: colorScheme))
                            .multilineTextAlignment(.center)

                        Text(model.arrivalNameText)
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                            .multilineTextAlignment(.leading)
                            .padding(.top, 14)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Text(model.arrivalCoordinatesText)
                            .font(.system(size: 14, weight: .regular, design: .monospaced))
                            .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                            .padding(.top, 6)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        Button(action: model.resetArrivalStatus) {
                            Text(model.text("create_next_destination"))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(AppTheme.primary(for: colorScheme))
                        .padding(.top, 22)
                    }
                    .padding(.horizontal, 30)
                } else {
                    VStack(spacing: 0) {
                        ArrowDisplayView(rotation: model.arrowRotationDegrees, loading: model.shouldShowLoadingArrow)
                            .frame(width: 208, height: 208)

                        Text(model.displayDistanceText)
                            .font(model.currentDistanceMeters == nil ? .system(size: 40, weight: .bold) : .system(size: 56, weight: .bold, design: .monospaced))
                            .foregroundStyle(AppTheme.onSurface(for: colorScheme))
                            .padding(.top, 20)
                            .multilineTextAlignment(.center)

                        Text(model.displayDirectionText)
                            .font(.system(size: 30, weight: .regular))
                            .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                            .padding(.top, 10)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.horizontal, 20)
                }

                Spacer(minLength: 0)
            }
        }
    }
}

private struct ArrowDisplayView: View {
    let rotation: Double
    let loading: Bool

    @State private var spinning = false

    var body: some View {
        AppResourceImage(name: "yjsnpi")
            .scaledToFit()
            .padding(16)
            .rotationEffect(.degrees(loading ? (spinning ? 360 : 0) : rotation))
            .animation(
                loading ? .linear(duration: 1.4).repeatForever(autoreverses: false) : nil,
                value: spinning
            )
            .onAppear {
                spinning = loading
            }
            .onChange(of: loading) { newValue in
                spinning = newValue
            }
    }
}

struct WelcomeScreen: View {
    @ObservedObject var model: AppModel
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        ZStack {
            AppTheme.backgroundGradient(for: colorScheme)
                .ignoresSafeArea()

            VStack(alignment: .leading, spacing: 0) {
                Text(model.text("welcome_title"))
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(AppTheme.onSurface(for: colorScheme))

                Text(model.text("welcome_message"))
                    .font(.system(size: 15))
                    .foregroundStyle(AppTheme.onSurfaceVariant(for: colorScheme))
                    .padding(.top, 14)

                Spacer()

                Button(action: model.completeWelcome) {
                    Text(model.text("welcome_start_button"))
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .tint(AppTheme.primary(for: colorScheme))
            }
            .padding(24)
        }
    }
}

struct IconCircleButton: View {
    let systemName: String
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let icon = Image(systemName: systemName)
            .font(.system(size: 18, weight: .semibold))
            .foregroundStyle(AppTheme.onSurface(for: colorScheme))
            .frame(width: 48, height: 48)

        if #available(iOS 26.0, *) {
            icon.glassEffect(.regular.interactive(), in: .circle)
        } else {
            icon.background(
                Circle()
                    .fill(AppTheme.surfaceCard(for: colorScheme))
                    .overlay(
                        Circle().stroke(AppTheme.outline(for: colorScheme), lineWidth: 1)
                    )
            )
        }
    }
}

struct ToastView: View {
    let message: String
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let toast = Text(message)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(AppTheme.onSurface(for: colorScheme))
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .frame(maxWidth: .infinity)

        if #available(iOS 26.0, *) {
            toast.glassEffect(.regular, in: .rect(cornerRadius: 16))
        } else {
            toast.background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(AppTheme.surfaceCard(for: colorScheme))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(AppTheme.outline(for: colorScheme), lineWidth: 1)
                    )
            )
        }
    }
}
