import Foundation
import GRDB
import PrintCraftCore

extension Customer: FetchableRecord, PersistableRecord {
    public static let databaseTableName = "customers"
    public static let databaseColumnEncodingStrategy = DatabaseColumnEncodingStrategy.convertToSnakeCase
    public static let databaseColumnDecodingStrategy = DatabaseColumnDecodingStrategy.convertFromSnakeCase
}

extension PrintOrder: FetchableRecord, PersistableRecord {
    public static let databaseTableName = "print_orders"
    public static let databaseColumnEncodingStrategy = DatabaseColumnEncodingStrategy.convertToSnakeCase
    public static let databaseColumnDecodingStrategy = DatabaseColumnDecodingStrategy.convertFromSnakeCase
}

extension OrderPhotoItem: FetchableRecord, PersistableRecord {
    public static let databaseTableName = "order_photo_items"
    public static let databaseColumnEncodingStrategy = DatabaseColumnEncodingStrategy.convertToSnakeCase
    public static let databaseColumnDecodingStrategy = DatabaseColumnDecodingStrategy.convertFromSnakeCase
}

extension ServiceItem: FetchableRecord, PersistableRecord {
    public static let databaseTableName = "service_items"
    public static let databaseColumnEncodingStrategy = DatabaseColumnEncodingStrategy.convertToSnakeCase
    public static let databaseColumnDecodingStrategy = DatabaseColumnDecodingStrategy.convertFromSnakeCase
}

extension OrderAddonItem: FetchableRecord, PersistableRecord {
    public static let databaseTableName = "order_addon_items"
    public static let databaseColumnEncodingStrategy = DatabaseColumnEncodingStrategy.convertToSnakeCase
    public static let databaseColumnDecodingStrategy = DatabaseColumnDecodingStrategy.convertFromSnakeCase
}

extension PrintPreset: FetchableRecord, PersistableRecord {
    public static let databaseTableName = "print_presets"
    public static let databaseColumnEncodingStrategy = DatabaseColumnEncodingStrategy.convertToSnakeCase
    public static let databaseColumnDecodingStrategy = DatabaseColumnDecodingStrategy.convertFromSnakeCase
}

extension PrinterConfiguration: FetchableRecord, PersistableRecord {
    public static let databaseTableName = "printer_configurations"

    private static let keyToColumn: [String: String] = [
        "id": "id",
        "printerName": "printer_name",
        "driverName": "driver_name",
        "iccProfileRelPath": "icc_profile_rel_path",
        "outputColorSpace": "output_color_space",
        "offsetTopMm": "offset_top_mm",
        "offsetBottomMm": "offset_bottom_mm",
        "offsetLeftMm": "offset_left_mm",
        "offsetRightMm": "offset_right_mm",
        "defaultResolutionDpi": "default_resolution_dpi",
        "supportedPaperSizes": "supported_paper_sizes_json"
    ]

    private static let columnToKey: [String: String] = Dictionary(
        uniqueKeysWithValues: keyToColumn.map { ($0.value, $0.key) }
    )

    public static let databaseColumnEncodingStrategy = DatabaseColumnEncodingStrategy.custom { codingKey in
        keyToColumn[codingKey.stringValue] ?? codingKey.stringValue
    }

    public static let databaseColumnDecodingStrategy = DatabaseColumnDecodingStrategy.custom { column in
        DatabaseCodingKey(stringValue: columnToKey[column] ?? column)
    }
}

extension PrintTemplate: FetchableRecord, PersistableRecord {
    public static let databaseTableName = "print_templates"
    public static let databaseColumnEncodingStrategy = DatabaseColumnEncodingStrategy.convertToSnakeCase
    public static let databaseColumnDecodingStrategy = DatabaseColumnDecodingStrategy.convertFromSnakeCase
}

extension InstalledAIModel: FetchableRecord, PersistableRecord {
    public static let databaseTableName = "installed_ai_models"
    public static let databaseColumnEncodingStrategy = DatabaseColumnEncodingStrategy.convertToSnakeCase
    public static let databaseColumnDecodingStrategy = DatabaseColumnDecodingStrategy.convertFromSnakeCase
}

extension Order3DMetadata: FetchableRecord, PersistableRecord {
    public static let databaseTableName = "order_3d_metadata"
    public static let databaseColumnEncodingStrategy = DatabaseColumnEncodingStrategy.convertToSnakeCase
    public static let databaseColumnDecodingStrategy = DatabaseColumnDecodingStrategy.convertFromSnakeCase
}

private struct DatabaseCodingKey: CodingKey {
    let stringValue: String
    var intValue: Int? { nil }

    init(stringValue: String) {
        self.stringValue = stringValue
    }

    init?(intValue: Int) {
        return nil
    }
}
