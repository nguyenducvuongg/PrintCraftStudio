import Foundation
import GRDB
import PrintCraftCore

/// Central SQLite (WAL + FTS5 + Foreign Keys) database owner for PrintCraft Studio.
public final class AppDatabase: Sendable {
    public let dbWriter: any DatabaseWriter

    /// Opens or creates a file-backed WAL SQLite database at `path` and runs pending migrations.
    public convenience init(path: String) throws {
        if path == ":memory:" {
            try self.init(DatabaseQueue(configuration: Self.makeConfiguration(enableWal: false)))
            return
        }
        let fileURL = URL(fileURLWithPath: path)
        let directoryURL = fileURL.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directoryURL, withIntermediateDirectories: true)
        let dbPool = try DatabasePool(path: path, configuration: Self.makeConfiguration(enableWal: true))
        try self.init(dbPool)
    }

    /// Creates an isolated in-memory SQLite database with schema migrations and initial seed data.
    public static func inMemory() throws -> AppDatabase {
        let dbQueue = try DatabaseQueue(configuration: makeConfiguration(enableWal: false))
        return try AppDatabase(dbQueue)
    }

    /// Wraps an existing GRDB `DatabaseWriter` and ensures all schema migrations are applied.
    public init(_ dbWriter: any DatabaseWriter) throws {
        self.dbWriter = dbWriter
        try Self.migrator.migrate(dbWriter)
    }

    private static func makeConfiguration(enableWal: Bool) -> Configuration {
        var configuration = Configuration()
        configuration.foreignKeysEnabled = true
        if enableWal {
            configuration.journalMode = .wal
        }
        return configuration
    }

    private static var migrator: DatabaseMigrator {
        var migrator = DatabaseMigrator()
        migrator.registerMigration("v1_initial_schema") { database in
            try createCustomerTablesAndFts(in: database)
            try createServiceAndPresetTables(in: database)
            try createPrinterTemplateAndModelTables(in: database)
            try createPrintOrdersTable(in: database)
            try createOrderDetailTables(in: database)
            try createIndexes(in: database)
        }
        migrator.registerMigration("v2_seed_initial_catalog") { database in
            try SeedDataProvider.seedAll(in: database)
        }
        return migrator
    }
}

private extension AppDatabase {
    static func createCustomerTablesAndFts(in database: Database) throws {
        try database.execute(sql: """
        CREATE TABLE customers (
            id TEXT PRIMARY KEY NOT NULL,
            full_name TEXT NOT NULL,
            phone TEXT NOT NULL,
            zalo_account TEXT,
            notes TEXT,
            customer_since DATETIME NOT NULL,
            total_orders_count INTEGER NOT NULL DEFAULT 0,
            total_spent_vnd INTEGER NOT NULL DEFAULT 0,
            outstanding_debt_vnd INTEGER NOT NULL DEFAULT 0,
            last_order_date DATETIME,
            updated_at DATETIME NOT NULL
        );

        CREATE VIRTUAL TABLE customers_fts USING fts5(
            full_name,
            phone,
            zalo_account,
            notes,
            content='customers',
            content_rowid='rowid',
            tokenize='unicode61 remove_diacritics 2'
        );

        CREATE TRIGGER customers_ai AFTER INSERT ON customers BEGIN
            INSERT INTO customers_fts(rowid, full_name, phone, zalo_account, notes)
            VALUES (new.rowid, new.full_name, new.phone, new.zalo_account, new.notes);
        END;

        CREATE TRIGGER customers_ad AFTER DELETE ON customers BEGIN
            INSERT INTO customers_fts(customers_fts, rowid, full_name, phone, zalo_account, notes)
            VALUES ('delete', old.rowid, old.full_name, old.phone, old.zalo_account, old.notes);
        END;

        CREATE TRIGGER customers_au AFTER UPDATE ON customers BEGIN
            INSERT INTO customers_fts(customers_fts, rowid, full_name, phone, zalo_account, notes)
            VALUES ('delete', old.rowid, old.full_name, old.phone, old.zalo_account, old.notes);
            INSERT INTO customers_fts(rowid, full_name, phone, zalo_account, notes)
            VALUES (new.rowid, new.full_name, new.phone, new.zalo_account, new.notes);
        END;
        """)
    }

    static func createServiceAndPresetTables(in database: Database) throws {
        try database.execute(sql: """
        CREATE TABLE service_items (
            id TEXT PRIMARY KEY NOT NULL,
            name TEXT NOT NULL,
            applicable_kind TEXT NOT NULL DEFAULT 'photo_2d',
            pricing_unit TEXT NOT NULL DEFAULT 'per_photo',
            unit_price_vnd INTEGER NOT NULL,
            tiered_price_threshold INTEGER,
            tiered_unit_price_vnd INTEGER,
            default_photo_width_mm REAL NOT NULL,
            default_photo_height_mm REAL NOT NULL,
            default_paper_size TEXT NOT NULL,
            default_quantity_per_set INTEGER,
            is_addon INTEGER NOT NULL DEFAULT 0
        );

        CREATE TABLE print_presets (
            id TEXT PRIMARY KEY NOT NULL,
            preset_name TEXT NOT NULL,
            paper_size TEXT NOT NULL,
            custom_paper_width_mm REAL,
            custom_paper_height_mm REAL,
            photo_width_mm REAL NOT NULL,
            photo_height_mm REAL NOT NULL,
            gap_between_photos_mm REAL NOT NULL,
            margin_top_mm REAL NOT NULL,
            margin_bottom_mm REAL NOT NULL,
            margin_left_mm REAL NOT NULL,
            margin_right_mm REAL NOT NULL,
            bleed_margin_mm REAL NOT NULL,
            border_type TEXT NOT NULL,
            corner_radius_mm REAL NOT NULL,
            has_cut_lines INTEGER NOT NULL,
            cut_line_style TEXT NOT NULL DEFAULT 'margin_ticks',
            cut_line_thickness_pt REAL NOT NULL DEFAULT 0.35,
            cut_line_contrast_mode TEXT NOT NULL DEFAULT 'high_contrast_dual_tone',
            manual_cut_optimization INTEGER NOT NULL DEFAULT 1,
            show_margin_cut_labels INTEGER NOT NULL DEFAULT 1
        );
        """)
    }

    static func createPrinterTemplateAndModelTables(in database: Database) throws {
        try database.execute(sql: """
        CREATE TABLE printer_configurations (
            id TEXT PRIMARY KEY NOT NULL,
            printer_name TEXT NOT NULL,
            driver_name TEXT NOT NULL,
            icc_profile_rel_path TEXT,
            output_color_space TEXT NOT NULL DEFAULT 'srgb',
            offset_top_mm REAL NOT NULL DEFAULT 0.0,
            offset_bottom_mm REAL NOT NULL DEFAULT 0.0,
            offset_left_mm REAL NOT NULL DEFAULT 0.0,
            offset_right_mm REAL NOT NULL DEFAULT 0.0,
            default_resolution_dpi INTEGER NOT NULL DEFAULT 300,
            supported_paper_sizes_json TEXT NOT NULL
        );

        CREATE TABLE print_templates (
            id TEXT PRIMARY KEY NOT NULL,
            template_name TEXT NOT NULL,
            category TEXT NOT NULL,
            season_type TEXT,
            preview_thumbnail_rel_path TEXT NOT NULL,
            paper_size TEXT NOT NULL,
            layout_mode TEXT NOT NULL,
            default_border TEXT NOT NULL,
            default_corner_radius_mm REAL NOT NULL,
            frame_overlay_rel_path TEXT,
            is_built_in INTEGER NOT NULL DEFAULT 1
        );

        CREATE TABLE installed_ai_models (
            model_id TEXT PRIMARY KEY NOT NULL,
            display_name TEXT NOT NULL,
            category TEXT NOT NULL,
            runtime TEXT NOT NULL,
            download_source_url TEXT,
            expected_sha256 TEXT,
            estimated_download_mb INTEGER NOT NULL,
            estimated_peak_ram_gb REAL NOT NULL,
            requires_vae_tiling INTEGER NOT NULL DEFAULT 0,
            local_rel_path TEXT,
            status TEXT NOT NULL DEFAULT 'not_installed'
        );
        """)
    }

    static func createPrintOrdersTable(in database: Database) throws {
        try database.execute(sql: """
        CREATE TABLE print_orders (
            id TEXT PRIMARY KEY NOT NULL,
            order_code TEXT NOT NULL UNIQUE,
            order_name TEXT NOT NULL,
            order_kind TEXT NOT NULL DEFAULT 'photo_2d',
            customer_id TEXT REFERENCES customers(id) ON DELETE SET NULL,
            status TEXT NOT NULL DEFAULT 'new',
            payment_status TEXT NOT NULL DEFAULT 'unpaid',
            total_amount_vnd INTEGER NOT NULL DEFAULT 0,
            paid_amount_vnd INTEGER NOT NULL DEFAULT 0,
            unpaid_amount_vnd INTEGER NOT NULL DEFAULT 0,
            paper_size TEXT NOT NULL DEFAULT 'A4',
            custom_paper_width_mm REAL,
            custom_paper_height_mm REAL,
            layout_mode TEXT NOT NULL DEFAULT 'grid',
            gap_between_photos_mm REAL NOT NULL DEFAULT 2.0,
            margin_top_mm REAL NOT NULL DEFAULT 5.0,
            margin_bottom_mm REAL NOT NULL DEFAULT 5.0,
            margin_left_mm REAL NOT NULL DEFAULT 5.0,
            margin_right_mm REAL NOT NULL DEFAULT 5.0,
            bleed_margin_mm REAL NOT NULL DEFAULT 1.5,
            has_cut_lines INTEGER NOT NULL DEFAULT 1,
            cut_line_style TEXT NOT NULL DEFAULT 'margin_ticks',
            cut_line_thickness_pt REAL NOT NULL DEFAULT 0.35,
            cut_line_contrast_mode TEXT NOT NULL DEFAULT 'high_contrast_dual_tone',
            manual_cut_optimization INTEGER NOT NULL DEFAULT 1,
            show_margin_cut_labels INTEGER NOT NULL DEFAULT 1,
            primary_service_id TEXT REFERENCES service_items(id) ON DELETE SET NULL,
            preset_id TEXT REFERENCES print_presets(id) ON DELETE SET NULL,
            template_id TEXT REFERENCES print_templates(id) ON DELETE SET NULL,
            print_target TEXT NOT NULL DEFAULT 'export_pdf',
            apply_printer_calibration_to_pdf INTEGER NOT NULL DEFAULT 0,
            is_internal_batch_run INTEGER NOT NULL DEFAULT 0,
            target_printer_id TEXT REFERENCES printer_configurations(id) ON DELETE SET NULL,
            storage_mode TEXT NOT NULL DEFAULT 'bookmark_reference',
            exported_pdf_rel_path TEXT,
            purged_at DATETIME,
            created_at DATETIME NOT NULL,
            updated_at DATETIME NOT NULL
        );
        """)
    }

    static func createOrderDetailTables(in database: Database) throws {
        try database.execute(sql: """
        CREATE TABLE order_photo_items (
            id TEXT PRIMARY KEY NOT NULL,
            order_id TEXT NOT NULL REFERENCES print_orders(id) ON DELETE CASCADE,
            service_item_id TEXT REFERENCES service_items(id) ON DELETE SET NULL,
            source_origin_order_id TEXT,
            source_path_display TEXT NOT NULL,
            bookmark_data BLOB,
            archived_rel_path TEXT,
            source_kind TEXT NOT NULL DEFAULT 'image',
            pdf_page_index INTEGER,
            pixel_width INTEGER NOT NULL,
            pixel_height INTEGER NOT NULL,
            photo_width_mm REAL NOT NULL,
            photo_height_mm REAL NOT NULL,
            quantity INTEGER NOT NULL DEFAULT 1,
            crop_x REAL NOT NULL DEFAULT 0.5,
            crop_y REAL NOT NULL DEFAULT 0.5,
            crop_zoom REAL NOT NULL DEFAULT 1.0,
            brightness REAL NOT NULL DEFAULT 0.0,
            contrast REAL NOT NULL DEFAULT 0.0,
            temperature REAL NOT NULL DEFAULT 0.0,
            color_preset TEXT NOT NULL DEFAULT 'none',
            border_style TEXT NOT NULL DEFAULT 'none',
            corner_radius_mm REAL NOT NULL DEFAULT 0.0,
            enable_bleed INTEGER NOT NULL DEFAULT 1,
            frame_style_id TEXT,
            is_polaroid_mini INTEGER NOT NULL DEFAULT 0,
            is_gift_bonus_slot INTEGER NOT NULL DEFAULT 0,
            calculated_dpi REAL NOT NULL,
            is_blurry_warning INTEGER NOT NULL,
            ai_enhanced INTEGER NOT NULL DEFAULT 0,
            ai_enhancement_model TEXT NOT NULL DEFAULT 'none',
            enhanced_cache_rel_path TEXT,
            slot_order INTEGER NOT NULL DEFAULT 0
        );

        CREATE TABLE order_addon_items (
            id TEXT PRIMARY KEY NOT NULL,
            order_id TEXT NOT NULL REFERENCES print_orders(id) ON DELETE CASCADE,
            service_item_id TEXT NOT NULL REFERENCES service_items(id) ON DELETE RESTRICT,
            quantity INTEGER NOT NULL,
            applied_unit_price_vnd INTEGER NOT NULL,
            line_total_vnd INTEGER NOT NULL
        );

        CREATE TABLE order_3d_metadata (
            order_id TEXT PRIMARY KEY NOT NULL REFERENCES print_orders(id) ON DELETE CASCADE,
            project_ref_id TEXT NOT NULL,
            model_engine_id TEXT,
            target_height_mm REAL,
            estimated_volume_cm3 REAL,
            part_count INTEGER NOT NULL DEFAULT 1,
            connector_tolerance_mm REAL,
            manifest_rel_path TEXT
        );
        """)
    }

    static func createIndexes(in database: Database) throws {
        try database.execute(sql: """
        CREATE INDEX idx_customers_phone ON customers(phone);
        CREATE INDEX idx_customers_outstanding_debt ON customers(outstanding_debt_vnd);
        CREATE INDEX idx_print_templates_category_season ON print_templates(category, season_type);
        CREATE INDEX idx_print_orders_status_updated ON print_orders(status, updated_at);
        CREATE INDEX idx_print_orders_customer ON print_orders(customer_id);
        CREATE INDEX idx_print_orders_payment_status ON print_orders(payment_status);
        CREATE INDEX idx_order_photo_items_order_slot ON order_photo_items(order_id, slot_order);
        CREATE INDEX idx_order_addon_items_order ON order_addon_items(order_id);
        """)
    }
}
