import Foundation
import GRDB
import PrintCraftCore

/// Provides deterministic initial catalog records for first-launch database seeding.
public enum SeedDataProvider {
    private struct SeasonalDescriptor {
        let id: String
        let name: String
        let season: SeasonType
        let border: BorderStyle
        let radiusMm: Double

        init(_ id: String, _ name: String, _ season: SeasonType, _ border: BorderStyle, _ radiusMm: Double) {
            self.id = id
            self.name = name
            self.season = season
            self.border = border
            self.radiusMm = radiusMm
        }
    }

    private struct PresetDescriptor {
        let id: String
        let name: String
        let widthMm: Double
        let heightMm: Double
        let gapMm: Double
        let marginV: Double
        let marginH: Double
        let bleedMm: Double
        let border: BorderStyle
        let cutStyle: CutLineStyle
    }

    private struct AIModelDescriptor {
        let id: String
        let name: String
        let category: AIModelCategory
        let runtime: AIModelRuntime
        let downloadMb: Int
        let peakRamGb: Double
        let vaeTiling: Bool
        let status: AIModelInstallStatus
    }

    public static func defaultServices() -> [ServiceItem] {
        [
            .seedPhoto10x15(),
            .seedID3x4(),
            .seedPolaroidMini54x86(),
            .seedPolaroid6x9(),
            .seedEpPlastic()
        ]
    }

    public static func defaultPresets() -> [PrintPreset] {
        presetDescriptors.map { spec in
            PrintPreset(
                id: spec.id,
                presetName: spec.name,
                paperSize: .a4,
                photoWidthMm: spec.widthMm,
                photoHeightMm: spec.heightMm,
                gapBetweenPhotosMm: spec.gapMm,
                marginTopMm: spec.marginV,
                marginBottomMm: spec.marginV,
                marginLeftMm: spec.marginH,
                marginRightMm: spec.marginH,
                bleedMarginMm: spec.bleedMm,
                borderType: spec.border,
                cornerRadiusMm: 0.0,
                hasCutLines: true,
                cutLineStyle: spec.cutStyle,
                cutLineThicknessPt: 0.35,
                cutLineContrastMode: .highContrastDualTone,
                manualCutOptimization: true,
                showMarginCutLabels: true
            )
        }
    }

    public static func defaultTemplates() -> [PrintTemplate] {
        let seasonal = seasonalDescriptors.map { spec in
            PrintTemplate(
                id: spec.id,
                templateName: spec.name,
                category: .seasonal,
                seasonType: spec.season,
                previewThumbnailRelPath: "SeasonalFrames/\(spec.id)_thumb.png",
                paperSize: .a4,
                layoutMode: .grid,
                defaultBorder: spec.border,
                defaultCornerRadiusMm: spec.radiusMm,
                frameOverlayRelPath: "SeasonalFrames/\(spec.id)_overlay.svg",
                isBuiltIn: true
            )
        }
        return seasonal + specializedTemplates()
    }

    public static func defaultAIModels() -> [InstalledAIModel] {
        aiModelDescriptors.map { spec in
            InstalledAIModel(
                modelId: spec.id,
                displayName: spec.name,
                category: spec.category,
                runtime: spec.runtime,
                estimatedDownloadMb: spec.downloadMb,
                estimatedPeakRamGb: spec.peakRamGb,
                requiresVaeTiling: spec.vaeTiling,
                status: spec.status
            )
        }
    }

    public static func seedAll(in database: Database) throws {
        try insertIgnoringConflicts(defaultServices(), into: database)
        try insertIgnoringConflicts(defaultPresets(), into: database)
        try insertIgnoringConflicts(defaultTemplates(), into: database)
        try insertIgnoringConflicts(defaultAIModels(), into: database)
    }

    private static func insertIgnoringConflicts<Record: PersistableRecord>(
        _ records: [Record],
        into database: Database
    ) throws {
        for record in records {
            try record.insert(database, onConflict: .ignore)
        }
    }

    private static func specializedTemplates() -> [PrintTemplate] {
        [
            PrintTemplate(
                id: "tpl_spec_id_3x4",
                templateName: "Ảnh thẻ 3x4",
                category: .identityCard,
                seasonType: nil,
                previewThumbnailRelPath: "Templates/spec_id_3x4_thumb.png",
                paperSize: .a4,
                layoutMode: .repeat,
                defaultBorder: .thin,
                defaultCornerRadiusMm: 0.0,
                frameOverlayRelPath: nil,
                isBuiltIn: true
            ),
            PrintTemplate(
                id: "tpl_spec_polaroid_mini",
                templateName: "Polaroid Mini",
                category: .polaroid,
                seasonType: nil,
                previewThumbnailRelPath: "Templates/spec_polaroid_mini_thumb.png",
                paperSize: .a4,
                layoutMode: .grid,
                defaultBorder: .thickBase,
                defaultCornerRadiusMm: 0.0,
                frameOverlayRelPath: nil,
                isBuiltIn: true
            ),
            PrintTemplate(
                id: "tpl_spec_photobooth_4strip",
                templateName: "Photobooth 4 ảnh",
                category: .photobooth,
                seasonType: nil,
                previewThumbnailRelPath: "Templates/spec_photobooth_4_thumb.png",
                paperSize: .p10x15,
                layoutMode: .collage,
                defaultBorder: .thickBase,
                defaultCornerRadiusMm: 2.0,
                frameOverlayRelPath: "Templates/spec_photobooth_4_overlay.svg",
                isBuiltIn: true
            )
        ]
    }
}

extension SeedDataProvider {
    private static let presetDescriptors: [PresetDescriptor] = [
        PresetDescriptor(
            id: "preset_a4_grid_6x9",
            name: "A4 Lưới 6x9",
            widthMm: 60.0,
            heightMm: 90.0,
            gapMm: 3.0,
            marginV: 5.0,
            marginH: 5.0,
            bleedMm: 1.5,
            border: .none,
            cutStyle: .marginTicks
        ),
        PresetDescriptor(
            id: "preset_id_3x4_a4_max_49",
            name: "Ảnh Thẻ 3x4 Tối đa A4 (49 ô - cắt chung mép)",
            widthMm: 30.0,
            heightMm: 40.0,
            gapMm: 0.0,
            marginV: 5.5,
            marginH: 0.0,
            bleedMm: 0.0,
            border: .thin,
            cutStyle: .sharedCutLines
        ),
        PresetDescriptor(
            id: "preset_id_3x4_a4_safe_36",
            name: "Ảnh Thẻ 3x4 An toàn A4 (36 ô)",
            widthMm: 30.0,
            heightMm: 40.0,
            gapMm: 2.0,
            marginV: 5.0,
            marginH: 5.0,
            bleedMm: 1.0,
            border: .thin,
            cutStyle: .marginTicks
        ),
        PresetDescriptor(
            id: "preset_polaroid_mini_a4_10",
            name: "Polaroid Mini A4 (10 ô - 54x86 mm)",
            widthMm: 54.0,
            heightMm: 86.0,
            gapMm: 3.0,
            marginV: 7.5,
            marginH: 14.0,
            bleedMm: 1.5,
            border: .thickBase,
            cutStyle: .fullThroughLines
        )
    ]

    private static let seasonalDescriptors: [SeasonalDescriptor] = [
        // 8 flagship Christmas themes + 12 more Christmas themes (20 total)
        SeasonalDescriptor("tpl_xmas_snow_ice", "Trắng tuyết xanh băng", .christmas, .thin, 0),
        SeasonalDescriptor("tpl_xmas_pine_beige", "Be cây thông xanh lá nhạt", .christmas, .thin, 0),
        SeasonalDescriptor("tpl_xmas_cream_gold_dots", "Kem chấm vàng lấp lánh", .christmas, .thin, 0),
        SeasonalDescriptor("tpl_xmas_red_plaid", "Trắng ô kẻ đỏ mảnh", .christmas, .thin, 0),
        SeasonalDescriptor("tpl_xmas_gold_star", "Be sao vàng", .christmas, .thin, 0),
        SeasonalDescriptor("tpl_xmas_candy_cane", "Trắng kẹo gậy", .christmas, .thin, 0),
        SeasonalDescriptor("tpl_xmas_kraft_gift", "Linen hộp quà kraft", .christmas, .thickBase, 0),
        SeasonalDescriptor("tpl_xmas_pine_stripes", "Trắng sọc xanh thông", .christmas, .thin, 0),
        SeasonalDescriptor("tpl_xmas_holly_berry", "Trắng lá nhựa ruồi đỏ", .christmas, .thin, 0),
        SeasonalDescriptor("tpl_xmas_nordic_knit", "Đỏ len Bắc Âu", .christmas, .thickBase, 2),
        SeasonalDescriptor("tpl_xmas_velvet_emerald", "Nhung xanh lục bảo", .christmas, .thin, 0),
        SeasonalDescriptor("tpl_xmas_gingerbread", "Nâu bánh gừng ấm áp", .christmas, .thickBase, 2),
        SeasonalDescriptor("tpl_xmas_frost_silver", "Bạc sương giá tối giản", .christmas, .thin, 0),
        SeasonalDescriptor("tpl_xmas_mistletoe_mint", "Xanh bạc hà tầm gửi", .christmas, .thin, 0),
        SeasonalDescriptor("tpl_xmas_candle_warm", "Kem nến vàng ấm", .christmas, .thickBase, 0),
        SeasonalDescriptor("tpl_xmas_reindeer_kraft", "Kraft tuần lộc cổ điển", .christmas, .thickBase, 0),
        SeasonalDescriptor("tpl_xmas_midnight_stars", "Xanh đêm sao tuyết", .christmas, .thin, 0),
        SeasonalDescriptor("tpl_xmas_cinnamon_plaid", "Caro quế hồi mùa đông", .christmas, .thin, 0),
        SeasonalDescriptor("tpl_xmas_ribbon_ivory", "Ngà ruy-băng đỏ", .christmas, .thin, 0),
        SeasonalDescriptor("tpl_xmas_pinecone_cream", "Kem quả thông mộc", .christmas, .thickBase, 2),
        // 12 Tet themes
        SeasonalDescriptor("tpl_tet_apricot_gold", "Vàng mai khai xuân", .tet, .thin, 0),
        SeasonalDescriptor("tpl_tet_peach_blossom", "Hồng đào Nhật Tân", .tet, .thin, 0),
        SeasonalDescriptor("tpl_tet_crimson_lucky", "Đỏ son lì xì may mắn", .tet, .thickBase, 2),
        SeasonalDescriptor("tpl_tet_lantern_silk", "Lụa đỏ đèn lồng phố cổ", .tet, .thin, 0),
        SeasonalDescriptor("tpl_tet_jade_banh_chung", "Xanh ngọc lá dong", .tet, .thin, 0),
        SeasonalDescriptor("tpl_tet_calligraphy_cream", "Giấy dó thư pháp xuân", .tet, .thickBase, 0),
        SeasonalDescriptor("tpl_tet_golden_cloud", "Vàng mây cát tường", .tet, .thin, 0),
        SeasonalDescriptor("tpl_tet_lacquer_plum", "Sơn mài cành đào", .tet, .thin, 0),
        SeasonalDescriptor("tpl_tet_bamboo_ivory", "Ngà trúc thanh tân", .tet, .thin, 0),
        SeasonalDescriptor("tpl_tet_firework_night", "Đêm pháo hoa giao thừa", .tet, .thin, 0),
        SeasonalDescriptor("tpl_tet_brocade_ruby", "Gấm đỏ hoa sen vàng", .tet, .thickBase, 2),
        SeasonalDescriptor("tpl_tet_spring_pastel", "Pastel nắng xuân dịu", .tet, .thin, 0),
        // 9 Teachers' Day themes
        SeasonalDescriptor("tpl_teachers_chalkboard", "Bảng xanh phấn trắng 20/11", .teachersDay, .thickBase, 0),
        SeasonalDescriptor("tpl_teachers_daisy_cream", "Kem hoa cúc tri ân", .teachersDay, .thin, 0),
        SeasonalDescriptor("tpl_teachers_notebook_grid", "Trang vở ô ly kỷ niệm", .teachersDay, .thin, 0),
        SeasonalDescriptor("tpl_teachers_sunflower_gold", "Hướng dương nắng sớm", .teachersDay, .thin, 0),
        SeasonalDescriptor("tpl_teachers_vintage_kraft", "Kraft lưu bút học trò", .teachersDay, .thickBase, 0),
        SeasonalDescriptor("tpl_teachers_lavender_ribbon", "Tím oải hương lời chúc", .teachersDay, .thin, 0),
        SeasonalDescriptor("tpl_teachers_mint_laurel", "Xanh nguyệt quế thanh lịch", .teachersDay, .thin, 0),
        SeasonalDescriptor("tpl_teachers_ivory_gold_pen", "Ngà ngòi bút vàng", .teachersDay, .thin, 0),
        SeasonalDescriptor("tpl_teachers_coral_bouquet", "San hô bó hoa lớp học", .teachersDay, .thin, 2),
        // 9 Summer themes
        SeasonalDescriptor("tpl_summer_sea_breeze", "Xanh biển gió hè", .summer, .thin, 0),
        SeasonalDescriptor("tpl_summer_sunset_coral", "Hoàng hôn san hô", .summer, .thin, 0),
        SeasonalDescriptor("tpl_summer_lemon_cream", "Kem chanh vàng tươi", .summer, .thickBase, 2),
        SeasonalDescriptor("tpl_summer_palm_linen", "Linen lá cọ nhiệt đới", .summer, .thickBase, 0),
        SeasonalDescriptor("tpl_summer_sky_clouds", "Trời xanh mây trắng", .summer, .thin, 0),
        SeasonalDescriptor("tpl_summer_sand_minimal", "Cát biển tối giản", .summer, .thin, 0),
        SeasonalDescriptor("tpl_summer_terracotta_arc", "Đất nung nắng Địa Trung Hải", .summer, .thin, 2),
        SeasonalDescriptor("tpl_summer_mint_wave", "Sóng xanh bạc hà", .summer, .thin, 0),
        SeasonalDescriptor("tpl_summer_film_border", "Viền phim cuộn mùa hè", .summer, .thickBase, 0)
    ]

    private static let aiModelDescriptors: [AIModelDescriptor] = [
        AIModelDescriptor(
            id: "real-esrgan-x4-coreml",
            name: "Real-ESRGAN x4 (Core ML)",
            category: .upscale2D,
            runtime: .coreml,
            downloadMb: 68,
            peakRamGb: 1.2,
            vaeTiling: false,
            status: .notInstalled
        ),
        AIModelDescriptor(
            id: "gfpgan-face-restore-coreml",
            name: "GFPGAN Face Restore (Core ML)",
            category: .upscale2D,
            runtime: .coreml,
            downloadMb: 340,
            peakRamGb: 1.4,
            vaeTiling: false,
            status: .notInstalled
        ),
        AIModelDescriptor(
            id: "seedvr2-3b-mlx-int8",
            name: "SeedVR2 3B INT8 (MLX Recommended)",
            category: .upscale2D,
            runtime: .mlxSwift,
            downloadMb: 3_200,
            peakRamGb: 8.5,
            vaeTiling: false,
            status: .notInstalled
        ),
        AIModelDescriptor(
            id: "seedvr2-3b-mlx-fp16",
            name: "SeedVR2 3B FP16 (MLX High Fidelity)",
            category: .upscale2D,
            runtime: .mlxSwift,
            downloadMb: 7_900,
            peakRamGb: 13.5,
            vaeTiling: false,
            status: .notInstalled
        ),
        AIModelDescriptor(
            id: "seedvr2-7b-q4",
            name: "SeedVR2 7B Q4 (MLX VAE Tiling)",
            category: .upscale2D,
            runtime: .mlxSwift,
            downloadMb: 7_400,
            peakRamGb: 16.5,
            vaeTiling: true,
            status: .notInstalled
        ),
        AIModelDescriptor(
            id: "birefnet-bg-remove-onnx",
            name: "BiRefNet Background Removal (Phase 2)",
            category: .bgRemove,
            runtime: .pythonMps,
            downloadMb: 450,
            peakRamGb: 2.2,
            vaeTiling: false,
            status: .phase2Planned
        ),
        AIModelDescriptor(
            id: "hunyuan3d-2mini-turbo",
            name: "Hunyuan3D-2mini-Turbo (Recommended 3D)",
            category: .gen3D,
            runtime: .pythonMps,
            downloadMb: 3_100,
            peakRamGb: 8.5,
            vaeTiling: false,
            status: .phase2Planned
        ),
        AIModelDescriptor(
            id: "hunyuan3d-2mv-turbo",
            name: "Hunyuan3D-2mv-Turbo (4-View 3D)",
            category: .gen3D,
            runtime: .pythonMps,
            downloadMb: 6_300,
            peakRamGb: 14.0,
            vaeTiling: false,
            status: .phase2Planned
        ),
        AIModelDescriptor(
            id: "triposr",
            name: "TripoSR (Fast 3D Draft)",
            category: .gen3D,
            runtime: .pythonMps,
            downloadMb: 1_600,
            peakRamGb: 5.0,
            vaeTiling: false,
            status: .phase2Planned
        ),
        AIModelDescriptor(
            id: "triposg",
            name: "TripoSG (Single-Image Sharp 3D)",
            category: .gen3D,
            runtime: .pythonMps,
            downloadMb: 4_800,
            peakRamGb: 7.5,
            vaeTiling: false,
            status: .phase2Planned
        ),
        AIModelDescriptor(
            id: "pixal3d-mlx",
            name: "Pixal3D-MLX (Apple Silicon Native 3D)",
            category: .gen3D,
            runtime: .pythonMlx,
            downloadMb: 4_500,
            peakRamGb: 6.0,
            vaeTiling: false,
            status: .phase2Planned
        ),
        AIModelDescriptor(
            id: "trellis-512-mlx",
            name: "TRELLIS 512 (High-Detail 3D)",
            category: .gen3D,
            runtime: .pythonMlx,
            downloadMb: 11_500,
            peakRamGb: 17.5,
            vaeTiling: true,
            status: .phase2Planned
        )
    ]
}

public extension ServiceItem {
    static func seedPhoto10x15() -> ServiceItem {
        ServiceItem(
            id: "svc_photo_10x15",
            name: "In ảnh 10x15",
            applicableKind: .photo2D,
            pricingUnit: .perPhoto,
            unitPriceVnd: 3_000,
            tieredPriceThreshold: 50,
            tieredUnitPriceVnd: 2_500,
            defaultPhotoWidthMm: 100.0,
            defaultPhotoHeightMm: 150.0,
            defaultPaperSize: .a4,
            defaultQuantityPerSet: nil,
            isAddon: false
        )
    }

    static func seedID3x4() -> ServiceItem {
        ServiceItem(
            id: "svc_id_3x4",
            name: "Ảnh thẻ 3x4",
            applicableKind: .photo2D,
            pricingUnit: .perSet,
            unitPriceVnd: 30_000,
            defaultPhotoWidthMm: 30.0,
            defaultPhotoHeightMm: 40.0,
            defaultPaperSize: .p10x15,
            defaultQuantityPerSet: 6,
            isAddon: false
        )
    }

    static func seedPolaroidMini54x86() -> ServiceItem {
        ServiceItem(
            id: "svc_polaroid_mini_54x86",
            name: "Polaroid Mini 54x86",
            applicableKind: .photo2D,
            pricingUnit: .perPhoto,
            unitPriceVnd: 5_000,
            defaultPhotoWidthMm: 54.0,
            defaultPhotoHeightMm: 86.0,
            defaultPaperSize: .a4,
            defaultQuantityPerSet: nil,
            isAddon: false
        )
    }

    static func seedPolaroid6x9() -> ServiceItem {
        ServiceItem(
            id: "svc_polaroid_6x9",
            name: "Polaroid 6x9",
            applicableKind: .photo2D,
            pricingUnit: .perPhoto,
            unitPriceVnd: 5_000,
            defaultPhotoWidthMm: 60.0,
            defaultPhotoHeightMm: 90.0,
            defaultPaperSize: .a4,
            defaultQuantityPerSet: nil,
            isAddon: false
        )
    }

    static func seedEpPlastic() -> ServiceItem {
        ServiceItem(
            id: "svc_ep_plastic",
            name: "Ép plastic",
            applicableKind: .photo2D,
            pricingUnit: .perPhoto,
            unitPriceVnd: 2_000,
            defaultPhotoWidthMm: 100.0,
            defaultPhotoHeightMm: 150.0,
            defaultPaperSize: .a4,
            defaultQuantityPerSet: nil,
            isAddon: true
        )
    }
}
