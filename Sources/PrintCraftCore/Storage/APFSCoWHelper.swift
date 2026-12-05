import Darwin
import Foundation

/// Clones files or directories using APFS copy-on-write (`clonefile`), falling back to regular copying.
public enum APFSCoWHelper {
    /// Clones `src` to `dst` via `Darwin.clonefile`, falling back to `FileManager.copyItem` when unsupported.
    public static func cloneItem(at src: URL, to dst: URL) throws {
        let sourceURL = src.standardizedFileURL
        let destinationURL = dst.standardizedFileURL

        if Darwin.clonefile(sourceURL.path, destinationURL.path, 0) == 0 {
            return
        }

        try FileManager.default.copyItem(at: sourceURL, to: destinationURL)
    }
}
