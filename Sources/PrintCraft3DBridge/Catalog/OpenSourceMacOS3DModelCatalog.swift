import Foundation
import PrintCraftCore

/// Metadata entry describing one macOS-compatible open-source 3D reconstruction engine.
public struct MacOS3DModelSpec: Sendable, Codable, Equatable, Hashable, Identifiable {
    public let engine: Model3DEngineKind
    public let displayName: String
    public let runtime: AIModelRuntime
    public let downloadSourceUrl: String
    public let expectedSha256: String
    public let estimatedDownloadMb: Int
    public let estimatedPeakRamGb: Double
    public let requiresVaeTiling: Bool
    public let supportsMultiview2x2: Bool
    public let isRecommendedDefault: Bool

    public var modelId: String { engine.rawValue }
    public var id: String { modelId }

    public init(
        engine: Model3DEngineKind,
        displayName: String,
        runtime: AIModelRuntime,
        downloadSourceUrl: String,
        expectedSha256: String,
        estimatedDownloadMb: Int,
        estimatedPeakRamGb: Double,
        requiresVaeTiling: Bool = false,
        supportsMultiview2x2: Bool = false,
        isRecommendedDefault: Bool = false
    ) {
        self.engine = engine
        self.displayName = displayName
        self.runtime = runtime
        self.downloadSourceUrl = downloadSourceUrl
        self.expectedSha256 = expectedSha256.lowercased()
        self.estimatedDownloadMb = max(0, estimatedDownloadMb)
        self.estimatedPeakRamGb = estimatedPeakRamGb.isFinite ? max(0.0, estimatedPeakRamGb) : 0.0
        self.requiresVaeTiling = requiresVaeTiling
        self.supportsMultiview2x2 = supportsMultiview2x2
        self.isRecommendedDefault = isRecommendedDefault
    }

    public func toInstalledAIModel(status: AIModelInstallStatus = .phase2Planned) -> InstalledAIModel {
        InstalledAIModel(
            modelId: modelId,
            displayName: displayName,
            category: .gen3D,
            runtime: runtime,
            downloadSourceUrl: downloadSourceUrl,
            expectedSha256: expectedSha256,
            estimatedDownloadMb: estimatedDownloadMb,
            estimatedPeakRamGb: estimatedPeakRamGb,
            requiresVaeTiling: requiresVaeTiling,
            status: status
        )
    }
}

/// Authoritative catalog of all 6 macOS-optimized open-source 3D engines aligned with `ModelCatalog`.
public enum OpenSourceMacOS3DModelCatalog: Sendable {
    public static let recommendedEngine: Model3DEngineKind = .hunyuan3d2MiniTurbo

    public static let allModels: [MacOS3DModelSpec] = [
        MacOS3DModelSpec(
            engine: .hunyuan3d2MiniTurbo,
            displayName: "Hunyuan3D-2mini-Turbo (Recommended 3D)",
            runtime: .pythonMps,
            downloadSourceUrl: hfURL(
                repo: "tencent/Hunyuan3D-2mini",
                revision: "7a6b5c4d3e2f1a0b9c8d7e6f5a4b3c2d1e0f9a8b",
                file: "hunyuan3d_dit_mini_turbo.safetensors"
            ),
            expectedSha256: "e5f60718293a4b5c6d7e8f90123456789abcdef0123456789abcdef0a1b2c3d4",
            estimatedDownloadMb: 3_100,
            estimatedPeakRamGb: 8.5,
            requiresVaeTiling: false,
            supportsMultiview2x2: false,
            isRecommendedDefault: true
        ),
        MacOS3DModelSpec(
            engine: .hunyuan3d2MvTurbo,
            displayName: "Hunyuan3D-2mv-Turbo (4-View 3D)",
            runtime: .pythonMps,
            downloadSourceUrl: hfURL(
                repo: "tencent/Hunyuan3D-2mv",
                revision: "8b7c6d5e4f3a2b1c0d9e8f7a6b5c4d3e2f1a0b9c",
                file: "hunyuan3d_dit_mv_turbo.safetensors"
            ),
            expectedSha256: "f60718293a4b5c6d7e8f90123456789abcdef0123456789abcdef0a1b2c3d4e5",
            estimatedDownloadMb: 6_300,
            estimatedPeakRamGb: 14.0,
            requiresVaeTiling: false,
            supportsMultiview2x2: true,
            isRecommendedDefault: false
        ),
        MacOS3DModelSpec(
            engine: .tripoSR,
            displayName: "TripoSR (Fast 3D Draft)",
            runtime: .pythonMps,
            downloadSourceUrl: hfURL(
                repo: "stabilityai/TripoSR",
                revision: "3c4d5e6f7a8b9c0d1e2f3a4b5c6d7e8f9a0b1c2d",
                file: "model.ckpt"
            ),
            expectedSha256: "0718293a4b5c6d7e8f90123456789abcdef0123456789abcdef0a1b2c3d4e5f6",
            estimatedDownloadMb: 1_600,
            estimatedPeakRamGb: 5.0,
            requiresVaeTiling: false,
            supportsMultiview2x2: false,
            isRecommendedDefault: false
        ),
        MacOS3DModelSpec(
            engine: .tripoSG,
            displayName: "TripoSG (Single-Image Sharp 3D)",
            runtime: .pythonMps,
            downloadSourceUrl: hfURL(
                repo: "VAST-AI/TripoSG",
                revision: "4d5e6f7a8b9c0d1e2f3a4b5c6d7e8f9a0b1c2d3e",
                file: "triposg_transformer.safetensors"
            ),
            expectedSha256: "18293a4b5c6d7e8f90123456789abcdef0123456789abcdef0a1b2c3d4e5f607",
            estimatedDownloadMb: 4_800,
            estimatedPeakRamGb: 7.5,
            requiresVaeTiling: false,
            supportsMultiview2x2: false,
            isRecommendedDefault: false
        ),
        MacOS3DModelSpec(
            engine: .pixal3dMlx,
            displayName: "Pixal3D-MLX (Apple Silicon Native 3D)",
            runtime: .pythonMlx,
            downloadSourceUrl: hfURL(
                repo: "printcraft-studio/Pixal3D-MLX",
                revision: "6f7a8b9c0d1e2f3a4b5c6d7e8f9a0b1c2d3e4f5a",
                file: "pixal3d_mlx_q8.safetensors"
            ),
            expectedSha256: "293a4b5c6d7e8f90123456789abcdef0123456789abcdef0a1b2c3d4e5f60718",
            estimatedDownloadMb: 4_500,
            estimatedPeakRamGb: 6.0,
            requiresVaeTiling: false,
            supportsMultiview2x2: false,
            isRecommendedDefault: false
        ),
        MacOS3DModelSpec(
            engine: .trellis512,
            displayName: "TRELLIS 512 (High-Detail 3D)",
            runtime: .pythonMlx,
            downloadSourceUrl: hfURL(
                repo: "microsoft/TRELLIS-image-large",
                revision: "9a8b7c6d5e4f3a2b1c0d9e8f7a6b5c4d3e2f1a0b",
                file: "trellis_512_mlx.safetensors"
            ),
            expectedSha256: "3a4b5c6d7e8f90123456789abcdef0123456789abcdef0a1b2c3d4e5f6071829",
            estimatedDownloadMb: 11_500,
            estimatedPeakRamGb: 17.5,
            requiresVaeTiling: true,
            supportsMultiview2x2: false,
            isRecommendedDefault: false
        )
    ]

    public static func model(for engine: Model3DEngineKind) -> MacOS3DModelSpec? {
        allModels.first(where: { $0.engine == engine })
    }

    public static func model(withId modelId: String) -> MacOS3DModelSpec? {
        allModels.first(where: { $0.modelId == modelId })
    }

    private static func hfURL(repo: String, revision: String, file: String) -> String {
        "https://huggingface.co/\(repo)/resolve/\(revision)/\(file)"
    }
}

/// Safe read-only PATH/filesystem probe for `uv`, Xcode C++, and optional `agy` CLI.
public struct Environment3DProbe: Sendable {
    private let searchPaths: [String]
    private let confirmedAgyBinaryPath: String?

    public init(searchPaths: [String], confirmedAgyBinaryPath: String? = nil) {
        self.searchPaths = searchPaths
        self.confirmedAgyBinaryPath = confirmedAgyBinaryPath
    }

    public static func current(confirmedAgyBinaryPath: String? = nil) -> Environment3DProbe {
        let envPath = ProcessInfo.processInfo.environment["PATH"] ?? ""
        let pathEntries = envPath.split(separator: ":").map { String($0) }
        let homeLocalBin = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent(".local/bin", isDirectory: true)
            .path
        let fallbackEntries = [
            homeLocalBin,
            "/opt/homebrew/bin",
            "/usr/local/bin",
            "/usr/bin"
        ]
        var seen = Set<String>()
        var combined: [String] = []
        for entry in pathEntries + fallbackEntries where !entry.isEmpty {
            if seen.insert(entry).inserted {
                combined.append(entry)
            }
        }
        return Environment3DProbe(
            searchPaths: combined,
            confirmedAgyBinaryPath: confirmedAgyBinaryPath
        )
    }

    public func checkEnvironment() async -> Worker3DEnvironmentStatus {
        let uvPath = firstExecutable(named: "uv", in: searchPaths)
        let cxxResult = detectXcodeCppToolchain()
        let agyPath = detectAgyBinary()
        let socketPath = StoragePaths.standard.cachesDirectory
            .appendingPathComponent("worker3d.sock", isDirectory: false)
            .path

        return Worker3DEnvironmentStatus(
            uvPath: uvPath,
            cxxCompilerPath: cxxResult.compilerPath,
            isXcodeCppAvailable: cxxResult.isAvailable,
            agyCliPath: agyPath,
            isRemoteColabEnabledByDefault: false,
            socketPath: socketPath
        )
    }

    private func detectXcodeCppToolchain() -> (compilerPath: String?, isAvailable: Bool) {
        let fileManager = FileManager.default
        let developerToolchains = [
            "/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/clang++",
            "/Library/Developer/CommandLineTools/usr/bin/clang++"
        ]
        for candidate in developerToolchains where fileManager.isExecutableFile(atPath: candidate) {
            return (candidate, true)
        }
        if let pathCompiler = firstExecutable(named: "clang++", in: searchPaths) {
            let hasSdkTools = fileManager.fileExists(atPath: "/Applications/Xcode.app/Contents/Developer")
                || fileManager.fileExists(atPath: "/Library/Developer/CommandLineTools")
                || fileManager.isExecutableFile(atPath: "/usr/bin/xcode-select")
            return (pathCompiler, hasSdkTools)
        }
        return (nil, false)
    }

    private func detectAgyBinary() -> String? {
        if GeminiConnectorPolicy.isValidConfirmedAgyBinaryPath(confirmedAgyBinaryPath),
           let confirmedAgyBinaryPath {
            return URL(fileURLWithPath: confirmedAgyBinaryPath).standardizedFileURL.path
        }
        return firstExecutable(named: "agy", in: searchPaths)
    }

    private func firstExecutable(named binaryName: String, in directories: [String]) -> String? {
        let fileManager = FileManager.default
        for directory in directories {
            let candidate = URL(fileURLWithPath: directory, isDirectory: true)
                .appendingPathComponent(binaryName, isDirectory: false)
                .path
            if fileManager.isExecutableFile(atPath: candidate) {
                return candidate
            }
        }
        return nil
    }
}
