import AppKit
import Foundation
import PrintCraft2DEngine
import PrintCraftCore
import SwiftUI

struct TemplateGalleryView: View {
    @Bindable var store: StudioAppStore
    @State private var selectedSeason: SeasonType?
    @State private var selectedFrameId: String? = "tpl_xmas_snow_ice"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                specializedSection
                Divider()
                seasonalSection
            }
            .padding(12)
        }
    }

    private var specializedSection: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(store.t("gallery.specialized"))
                .font(.headline)

            specializedButton(store.t("gallery.id3x4Max49")) {
                applySpecializedID3x4(paper: .a4, max49: true)
            }
            specializedButton(store.t("gallery.id3x4Safe36")) {
                applySpecializedID3x4(paper: .a4, max49: false)
            }
            specializedButton(store.t("gallery.id3x4Ten10x15")) {
                applySpecializedID3x4(paper: .p10x15, max49: true)
            }
            specializedButton(store.t("gallery.polaroidMini10")) {
                store.layoutConfig.paperSize = .a4
                store.layoutConfig.layoutMode = .grid
                store.layoutConfig.allowRotation = true
                store.layoutConfig.marginMm = EdgeInsetsMm(top: 7.5, left: 14.0, bottom: 7.5, right: 14.0)
                store.layoutConfig.gapBetweenPhotosMm = 3.0
                store.layoutConfig.bleedMarginMm = 1.5
                store.layoutConfig.cutLineStyle = .fullThroughLines
                store.updateAllItemsDimensionsAndBorder(
                    widthMm: 54.0, heightMm: 86.0, border: .thickBase, isPolaroidMini: true
                )
                store.syncOrderLayoutSettings(templateId: .some("tpl_spec_polaroid_mini"))
            }
            specializedButton(store.t("gallery.photobooth4Strip")) {
                store.layoutConfig.layoutMode = .collage
                store.updateAllItemsDimensionsAndBorder(
                    widthMm: 42.0, heightMm: 31.5, border: .thickBase, cornerRadiusMm: 2.0
                )
                store.syncOrderLayoutSettings(templateId: .some("tpl_spec_photobooth_4strip"))
            }
        }
    }

    private var seasonalSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(store.t("gallery.title"))
                .font(.headline)

            seasonFilterBar

            HStack(spacing: 6) {
                Button(store.t("gallery.applyAll")) {
                    store.applySeasonalFrame(selectedFrameId, applyToAll: true)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.small)
                .disabled(selectedFrameId == nil)

                Button(store.t("gallery.applySelected")) {
                    store.applySeasonalFrame(selectedFrameId, applyToAll: false)
                }
                .controlSize(.small)
                .disabled(selectedFrameId == nil || store.selectedItemId == nil)

                Button(store.t("gallery.clearFrame")) {
                    store.applySeasonalFrame(nil, applyToAll: true)
                }
                .controlSize(.small)
            }

            LazyVGrid(columns: [GridItem(.adaptive(minimum: 112), spacing: 8)], spacing: 8) {
                ForEach(filteredFrames) { meta in
                    frameCard(meta)
                }
            }
        }
    }

    private var seasonFilterBar: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                seasonChip(nil, key: "gallery.allSeasons")
                seasonChip(.christmas, key: "gallery.christmas")
                seasonChip(.tet, key: "gallery.tet")
                seasonChip(.teachersDay, key: "gallery.teachersDay")
                seasonChip(.summer, key: "gallery.summer")
            }
        }
    }

    private func seasonChip(_ season: SeasonType?, key: String) -> some View {
        Button {
            selectedSeason = season
        } label: {
            Text(store.t(key))
                .font(.caption)
        }
        .buttonStyle(.bordered)
        .tint(selectedSeason == season ? .accentColor : .secondary)
        .controlSize(.small)
    }

    private func frameCard(_ meta: SeasonalFrameMetadata) -> some View {
        let isSelected = selectedFrameId == meta.id
        return Button {
            selectedFrameId = meta.id
            store.applySeasonalFrame(meta.id, applyToAll: true)
        } label: {
            VStack(spacing: 4) {
                ZStack(alignment: .topLeading) {
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.secondary.opacity(0.15))
                        .frame(height: 82)
                    if let url = SeasonalFrameBundle.overlayURL(forFrameId: meta.id),
                       let img = NSImage(contentsOf: url) {
                        Image(nsImage: img)
                            .resizable()
                            .scaledToFit()
                            .frame(height: 82)
                            .frame(maxWidth: .infinity)
                    }
                    if meta.isFlagshipChristmas {
                        Text(store.t("gallery.flagshipBadge"))
                            .font(.system(size: 8, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 4)
                            .padding(.vertical, 1)
                            .background(Color.red.opacity(0.85), in: Capsule())
                            .padding(3)
                    }
                }
                Text(meta.localizedName(for: store.lang))
                    .font(.caption2)
                    .lineLimit(2)
                    .multilineTextAlignment(.center)
            }
            .padding(6)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .stroke(
                        isSelected ? Color.accentColor : Color.secondary.opacity(0.25),
                        lineWidth: isSelected ? 2 : 1
                    )
            )
        }
        .buttonStyle(.plain)
    }

    private var filteredFrames: [SeasonalFrameMetadata] {
        guard let season = selectedSeason else {
            return SeasonalFrameBundle.allMetadata
        }
        return SeasonalFrameBundle.allMetadata.filter { $0.season == season }
    }

    private func specializedButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                Text(title)
                    .font(.caption)
                Spacer()
                Image(systemName: "wand.and.stars")
                    .font(.caption)
            }
        }
        .buttonStyle(.bordered)
        .controlSize(.small)
    }

    private func applySpecializedID3x4(paper: PaperSize, max49: Bool) {
        store.layoutConfig.paperSize = paper
        store.layoutConfig.layoutMode = .repeat
        store.layoutConfig.allowRotation = true
        if paper == .a4 && max49 {
            store.layoutConfig.marginMm = EdgeInsetsMm(top: 5.5, left: 0.0, bottom: 5.5, right: 0.0)
            store.layoutConfig.gapBetweenPhotosMm = 0.0
            store.layoutConfig.bleedMarginMm = 0.0
            store.layoutConfig.cutLineStyle = .sharedCutLines
        } else if paper == .p10x15 {
            store.layoutConfig.marginMm = EdgeInsetsMm(top: 0.0, left: 8.0, bottom: 0.0, right: 8.0)
            store.layoutConfig.gapBetweenPhotosMm = 0.0
            store.layoutConfig.bleedMarginMm = 0.0
            store.layoutConfig.cutLineStyle = .sharedCutLines
        } else {
            store.layoutConfig.marginMm = EdgeInsetsMm(all: 10.0)
            store.layoutConfig.gapBetweenPhotosMm = 2.0
            store.layoutConfig.bleedMarginMm = 1.0
            store.layoutConfig.cutLineStyle = .marginTicks
        }
        store.updateAllItemsDimensionsAndBorder(widthMm: 30.0, heightMm: 40.0, border: .thin, isPolaroidMini: false)
        store.syncOrderLayoutSettings(templateId: .some("tpl_spec_id_3x4"))
    }
}
