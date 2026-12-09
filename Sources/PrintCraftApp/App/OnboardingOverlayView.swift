import PrintCraftCore
import SwiftUI

struct OnboardingOverlayView: View {
    @Bindable var store: StudioAppStore
    @Environment(\.dismiss) private var dismiss
    @State private var currentSlide: Int = 0

    private var slides: [(symbol: String, titleKey: String, bodyKey: String)] {
        [
            ("doc.badge.plus", "onboarding.step1.title", "onboarding.step1.body"),
            ("tray.and.arrow.down.fill", "onboarding.step2.title", "onboarding.step2.body"),
            ("crop.rotate", "onboarding.step3.title", "onboarding.step3.body"),
            ("printer.filled.and.paper", "onboarding.step4.title", "onboarding.step4.body")
        ]
    }

    var body: some View {
        VStack(spacing: 20) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text(store.t("onboarding.title"))
                        .font(.title2.bold())
                    Text(store.t("onboarding.subtitle"))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Button(store.t("onboarding.skip")) {
                    dismiss()
                }
                .keyboardShortcut(.cancelAction)
            }

            Divider()

            slideCard

            Text(store.t("onboarding.shortcuts.title"))
                .font(.caption)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 8))

            footerControls
        }
        .padding(24)
        .frame(width: 580, height: 420)
    }

    private var slideCard: some View {
        let slide = slides[currentSlide]
        return VStack(spacing: 14) {
            Image(systemName: slide.symbol)
                .font(.system(size: 46))
                .foregroundStyle(.tint)
                .frame(height: 64)

            Text(store.t(slide.titleKey))
                .font(.title3.weight(.semibold))

            Text(store.t(slide.bodyKey))
                .font(.body)
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                .frame(maxWidth: 460)

            HStack(spacing: 8) {
                ForEach(slides.indices, id: \.self) { index in
                    Circle()
                        .fill(index == currentSlide ? Color.accentColor : Color.secondary.opacity(0.3))
                        .frame(width: 8, height: 8)
                }
            }
            .padding(.top, 8)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var footerControls: some View {
        HStack {
            Button(store.t("onboarding.prev")) {
                currentSlide = max(0, currentSlide - 1)
            }
            .disabled(currentSlide == 0)

            Spacer()

            if currentSlide < slides.count - 1 {
                Button(store.t("onboarding.next")) {
                    currentSlide = min(slides.count - 1, currentSlide + 1)
                }
                .buttonStyle(.borderedProminent)
            } else {
                Button(store.t("onboarding.done")) {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
                .keyboardShortcut(.defaultAction)
            }
        }
    }
}
