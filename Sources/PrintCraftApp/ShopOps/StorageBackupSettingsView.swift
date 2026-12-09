import AppKit
import Foundation
import PrintCraftCore
import PrintCraftShop
import SwiftUI

struct StorageBackupSettingsView: View {
    @Bindable var store: StudioAppStore
    @State private var lastBackupURL: URL?
    @State private var lastPurgeReport: PurgeReport?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text(store.t("backup.title"))
                    .font(.title3.bold())

                backupCard
                purgeCard
                externalRootCard
            }
            .padding(22)
        }
    }

    private var backupCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(store.t("backup.runBackup"), systemImage: "externaldrive.badge.checkmark")
                .font(.headline)

            Text(store.storagePaths.backupsDir.path)
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)

            if let lastBackupURL {
                Text(lastBackupURL.lastPathComponent)
                    .font(.caption.bold())
                    .foregroundStyle(.green)
            }

            Button(store.t("backup.runBackup")) {
                Task { lastBackupURL = await store.runDatabaseBackup() }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var purgeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(store.t("backup.runPurge"), systemImage: "trash.slash")
                .font(.headline)

            HStack(spacing: 12) {
                Button(store.t("backup.purgeDays14")) {
                    Task { lastPurgeReport = await store.runDeliveredPurge(olderThanDays: 14) }
                }
                Button(store.t("backup.purgeDays30")) {
                    Task { lastPurgeReport = await store.runDeliveredPurge(olderThanDays: 30) }
                }
            }

            if let report = lastPurgeReport {
                Text(
                    "\(report.purgedOrderIds.count) orders • "
                        + "\(report.removedArtifactCount) files • "
                        + "\(report.freedBytes / 1_024) KB"
                )
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private var externalRootCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label(store.t("backup.externalRoot"), systemImage: "folder.badge.gearshape")
                .font(.headline)

            Text(store.storagePaths.orders2DDir.path)
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)

            Text(store.storagePaths.modelsDir.path)
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                Button(store.t("backup.chooseFolder")) {
                    selectExternalRoot()
                }
                Button(store.t("backup.resetDefaultRoot")) {
                    store.preferences.externalStorageRootBookmark = nil
                }
                .disabled(store.preferences.externalStorageRootBookmark == nil)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 12))
    }

    private func selectExternalRoot() {
        let panel = NSOpenPanel()
        panel.canChooseFiles = false
        panel.canChooseDirectories = true
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url,
           let bookmark = try? SecurityScopedBookmarkService.createBookmark(for: url) {
            store.preferences.externalStorageRootBookmark = bookmark
        }
    }
}
