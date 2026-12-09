import CoreGraphics
import Foundation
import ImageIO
import PrintCraftCore

/// Metadata for a bundled seasonal frame PNG overlay in `PrintCraft2DEngine`.
public struct SeasonalFrameMetadata: Sendable, Codable, Equatable, Hashable, Identifiable {
    public let id: String
    public let vietnameseName: String
    public let englishName: String
    public let season: SeasonType
    public let defaultBorderStyle: BorderStyle
    public let defaultCornerRadiusMm: Double
    public let designAspectRatio: Double
    public let isFlagshipChristmas: Bool

    public init(
        id: String,
        vietnameseName: String,
        englishName: String,
        season: SeasonType,
        defaultBorderStyle: BorderStyle,
        defaultCornerRadiusMm: Double,
        designAspectRatio: Double = 2.0 / 3.0,
        isFlagshipChristmas: Bool = false
    ) {
        self.id = id
        self.vietnameseName = vietnameseName
        self.englishName = englishName
        self.season = season
        self.defaultBorderStyle = defaultBorderStyle
        self.defaultCornerRadiusMm = defaultCornerRadiusMm
        self.designAspectRatio = designAspectRatio
        self.isFlagshipChristmas = isFlagshipChristmas
    }

    public func localizedName(for language: AppLanguage) -> String {
        language == .vietnamese ? vietnameseName : englishName
    }
}

/// Resolves the 50 bundled transparent seasonal frame overlays packaged inside `PrintCraft2DEngine`.
public enum SeasonalFrameBundle: Sendable {
    public static let subdirectory = "SeasonalFrames"

    public static let allMetadata: [SeasonalFrameMetadata] =
        christmasMetadata + tetMetadata + teachersMetadata + summerMetadata

    public static let allFrameIDs: [String] = allMetadata.map(\.id)

    private static let metadataById: [String: SeasonalFrameMetadata] = Dictionary(
        uniqueKeysWithValues: allMetadata.map { ($0.id, $0) }
    )

    public static func metadata(forFrameId frameId: String) -> SeasonalFrameMetadata? {
        metadataById[frameId]
    }

    public static func displayName(forFrameId frameId: String, language: AppLanguage) -> String? {
        metadataById[frameId]?.localizedName(for: language)
    }

    public static func overlayURL(forFrameId frameId: String) -> URL? {
        guard metadataById[frameId] != nil else { return nil }
        return Bundle.module.url(
            forResource: frameId,
            withExtension: "png",
            subdirectory: subdirectory
        )
    }

    public static func overlayCGImage(forFrameId frameId: String) -> CGImage? {
        guard let url = overlayURL(forFrameId: frameId),
              let source = CGImageSourceCreateWithURL(url as CFURL, nil) else {
            return nil
        }
        return CGImageSourceCreateImageAtIndex(source, 0, nil)
    }
}

private extension SeasonalFrameBundle {
    static func item(
        _ id: String,
        _ vi: String,
        _ en: String,
        _ season: SeasonType,
        _ border: BorderStyle,
        _ radius: Double,
        flagship: Bool = false
    ) -> SeasonalFrameMetadata {
        SeasonalFrameMetadata(
            id: id,
            vietnameseName: vi,
            englishName: en,
            season: season,
            defaultBorderStyle: border,
            defaultCornerRadiusMm: radius,
            isFlagshipChristmas: flagship
        )
    }

    static let christmasMetadata: [SeasonalFrameMetadata] = [
        item("tpl_xmas_snow_ice", "Trắng tuyết xanh băng", "Snow & Ice Blue", .christmas, .thin, 0, flagship: true),
        item(
            "tpl_xmas_pine_beige",
            "Be cây thông xanh lá nhạt",
            "Pine & Sage Beige",
            .christmas,
            .thin,
            0,
            flagship: true
        ),
        item(
            "tpl_xmas_cream_gold_dots",
            "Kem chấm vàng lấp lánh",
            "Cream Gold Sparkle",
            .christmas,
            .thin,
            0,
            flagship: true
        ),
        item("tpl_xmas_red_plaid", "Trắng ô kẻ đỏ mảnh", "Fine Red Plaid", .christmas, .thin, 0, flagship: true),
        item("tpl_xmas_gold_star", "Be sao vàng", "Beige Gold Star", .christmas, .thin, 0, flagship: true),
        item("tpl_xmas_candy_cane", "Trắng kẹo gậy", "White Candy Cane", .christmas, .thin, 0, flagship: true),
        item(
            "tpl_xmas_kraft_gift",
            "Linen hộp quà kraft",
            "Kraft Gift Linen",
            .christmas,
            .thickBase,
            0,
            flagship: true
        ),
        item(
            "tpl_xmas_pine_stripes",
            "Trắng sọc xanh thông",
            "Pine Green Stripes",
            .christmas,
            .thin,
            0,
            flagship: true
        ),
        item(
            "tpl_xmas_holly_berry",
            "Trắng lá nhựa ruồi đỏ",
            "Holly & Red Berry",
            .christmas,
            .thin,
            0
        ),
        item("tpl_xmas_nordic_knit", "Đỏ len Bắc Âu", "Nordic Red Knit", .christmas, .thickBase, 2),
        item("tpl_xmas_velvet_emerald", "Nhung xanh lục bảo", "Emerald Velvet", .christmas, .thin, 0),
        item("tpl_xmas_gingerbread", "Nâu bánh gừng ấm áp", "Warm Gingerbread", .christmas, .thickBase, 2),
        item("tpl_xmas_frost_silver", "Bạc sương giá tối giản", "Minimal Silver Frost", .christmas, .thin, 0),
        item("tpl_xmas_mistletoe_mint", "Xanh bạc hà tầm gửi", "Mistletoe Mint", .christmas, .thin, 0),
        item("tpl_xmas_candle_warm", "Kem nến vàng ấm", "Warm Candlelight Cream", .christmas, .thickBase, 0),
        item("tpl_xmas_reindeer_kraft", "Kraft tuần lộc cổ điển", "Classic Reindeer Kraft", .christmas, .thickBase, 0),
        item("tpl_xmas_midnight_stars", "Xanh đêm sao tuyết", "Midnight Snow Stars", .christmas, .thin, 0),
        item("tpl_xmas_cinnamon_plaid", "Caro quế hồi mùa đông", "Winter Cinnamon Plaid", .christmas, .thin, 0),
        item("tpl_xmas_ribbon_ivory", "Ngà ruy-băng đỏ", "Ivory Red Ribbon", .christmas, .thin, 0),
        item("tpl_xmas_pinecone_cream", "Kem quả thông mộc", "Rustic Pinecone Cream", .christmas, .thickBase, 2)
    ]

    static let tetMetadata: [SeasonalFrameMetadata] = [
        item("tpl_tet_apricot_gold", "Vàng mai khai xuân", "Golden Apricot Blossom", .tet, .thin, 0),
        item("tpl_tet_peach_blossom", "Hồng đào Nhật Tân", "Pink Peach Blossom", .tet, .thin, 0),
        item("tpl_tet_crimson_lucky", "Đỏ son lì xì may mắn", "Lucky Crimson Envelope", .tet, .thickBase, 2),
        item("tpl_tet_lantern_silk", "Lụa đỏ đèn lồng phố cổ", "Red Lantern Silk", .tet, .thin, 0),
        item("tpl_tet_jade_banh_chung", "Xanh ngọc lá dong", "Jade Dong Leaf", .tet, .thin, 0),
        item("tpl_tet_calligraphy_cream", "Giấy dó thư pháp xuân", "Spring Calligraphy Paper", .tet, .thickBase, 0),
        item("tpl_tet_golden_cloud", "Vàng mây cát tường", "Auspicious Gold Cloud", .tet, .thin, 0),
        item("tpl_tet_lacquer_plum", "Sơn mài cành đào", "Lacquer Plum Branch", .tet, .thin, 0),
        item("tpl_tet_bamboo_ivory", "Ngà trúc thanh tân", "Fresh Ivory Bamboo", .tet, .thin, 0),
        item("tpl_tet_firework_night", "Đêm pháo hoa giao thừa", "Lunar New Year Fireworks", .tet, .thin, 0),
        item("tpl_tet_brocade_ruby", "Gấm đỏ hoa sen vàng", "Ruby Lotus Brocade", .tet, .thickBase, 2),
        item("tpl_tet_spring_pastel", "Pastel nắng xuân dịu", "Soft Spring Pastel", .tet, .thin, 0)
    ]

    static let teachersMetadata: [SeasonalFrameMetadata] = [
        item("tpl_teachers_chalkboard", "Bảng xanh phấn trắng 20/11", "Chalkboard Nov 20", .teachersDay, .thickBase, 0),
        item("tpl_teachers_daisy_cream", "Kem hoa cúc tri ân", "Gratitude Daisy Cream", .teachersDay, .thin, 0),
        item("tpl_teachers_notebook_grid", "Trang vở ô ly kỷ niệm", "School Notebook Grid", .teachersDay, .thin, 0),
        item("tpl_teachers_sunflower_gold", "Hướng dương nắng sớm", "Morning Sunflower", .teachersDay, .thin, 0),
        item(
            "tpl_teachers_vintage_kraft",
            "Kraft lưu bút học trò",
            "Student Yearbook Kraft",
            .teachersDay,
            .thickBase,
            0
        ),
        item(
            "tpl_teachers_lavender_ribbon",
            "Tím oải hương lời chúc",
            "Lavender Tribute Ribbon",
            .teachersDay,
            .thin,
            0
        ),
        item("tpl_teachers_mint_laurel", "Xanh nguyệt quế thanh lịch", "Mint Laurel Wreath", .teachersDay, .thin, 0),
        item("tpl_teachers_ivory_gold_pen", "Ngà ngòi bút vàng", "Ivory Gold Nib", .teachersDay, .thin, 0),
        item("tpl_teachers_coral_bouquet", "San hô bó hoa lớp học", "Coral Bouquet Frame", .teachersDay, .thin, 2)
    ]

    static let summerMetadata: [SeasonalFrameMetadata] = [
        item("tpl_summer_sea_breeze", "Xanh biển gió hè", "Summer Sea Breeze", .summer, .thin, 0),
        item("tpl_summer_sunset_coral", "Hoàng hôn san hô", "Coral Sunset", .summer, .thin, 0),
        item("tpl_summer_lemon_cream", "Kem chanh vàng tươi", "Fresh Lemon Cream", .summer, .thickBase, 2),
        item("tpl_summer_palm_linen", "Linen lá cọ nhiệt đới", "Tropical Palm Linen", .summer, .thickBase, 0),
        item("tpl_summer_sky_clouds", "Trời xanh mây trắng", "Blue Sky & Clouds", .summer, .thin, 0),
        item("tpl_summer_sand_minimal", "Cát biển tối giản", "Minimal Beach Sand", .summer, .thin, 0),
        item(
            "tpl_summer_terracotta_arc",
            "Đất nung nắng Địa Trung Hải",
            "Mediterranean Terracotta",
            .summer,
            .thin,
            2
        ),
        item("tpl_summer_mint_wave", "Sóng xanh bạc hà", "Mint Ocean Wave", .summer, .thin, 0),
        item(
            "tpl_summer_film_border",
            "Viền phim cuộn mùa hè",
            "Summer 35mm Film",
            .summer,
            .thickBase,
            0
        )
    ]
}
