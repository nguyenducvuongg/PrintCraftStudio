import Foundation

/// Errors thrown when validating storage identifiers or resolving child paths.
public enum StorageSecurityError: Error, Sendable, Equatable {
    case invalidOrderID
    case invalidProjectID
    case pathTraversalDetected
}

/// Validates order/project identifiers and guards filesystem child URLs against path traversal.
public enum IDValidator {
    /// Validates an order ID matching `^ord_[a-zA-Z0-9_-]{8,40}$`.
    @discardableResult
    public static func validateOrderID(_ id: String) throws -> String {
        guard id.hasPrefix("ord_") else {
            throw StorageSecurityError.invalidOrderID
        }
        let suffix = id.dropFirst(4)
        guard suffix.count >= 8, suffix.count <= 40 else {
            throw StorageSecurityError.invalidOrderID
        }
        for byte in suffix.utf8 {
            let isAllowed = (byte >= UInt8(ascii: "a") && byte <= UInt8(ascii: "z"))
                || (byte >= UInt8(ascii: "A") && byte <= UInt8(ascii: "Z"))
                || (byte >= UInt8(ascii: "0") && byte <= UInt8(ascii: "9"))
                || byte == UInt8(ascii: "_")
                || byte == UInt8(ascii: "-")
            if !isAllowed {
                throw StorageSecurityError.invalidOrderID
            }
        }
        return id
    }

    /// Validates a 3D project ID matching `^proj_[0-9]{4}$`.
    @discardableResult
    public static func validateProjectID(_ id: String) throws -> String {
        guard id.hasPrefix("proj_") else {
            throw StorageSecurityError.invalidProjectID
        }
        let suffix = id.dropFirst(5)
        guard suffix.count == 4 else {
            throw StorageSecurityError.invalidProjectID
        }
        for byte in suffix.utf8 where byte < UInt8(ascii: "0") || byte > UInt8(ascii: "9") {
            throw StorageSecurityError.invalidProjectID
        }
        return id
    }

    /// Resolves a single path component inside `parent` and ensures the standardized result cannot escape `parent`.
    public static func safeChildURL(parent: URL, childName: String) throws -> URL {
        guard !childName.isEmpty,
              childName != ".",
              childName != "..",
              !childName.contains("/"),
              !childName.contains("\\"),
              !childName.contains("\0") else {
            throw StorageSecurityError.pathTraversalDetected
        }

        let standardizedParent = parent.standardizedFileURL
        let candidate = standardizedParent.appendingPathComponent(childName, isDirectory: false).standardizedFileURL
        let parentPath = standardizedParent.path
        let childPath = candidate.path
        let parentPrefix = parentPath.hasSuffix("/") ? parentPath : parentPath + "/"

        guard childPath != parentPath, childPath.hasPrefix(parentPrefix) else {
            throw StorageSecurityError.pathTraversalDetected
        }
        return candidate
    }
}
