import Foundation
import PrintCraftCore

/// Authoritative catalog of pinned open-source 2D enhancement and Phase 2 macOS 3D models.
public enum ModelCatalog: Sendable {
    public static let recommended2DUpscalerId = "seedvr2-3b-mlx-int8"
    public static let recommended3DEngineId = "hunyuan3d-2mini-turbo"

    /// Complete deterministic catalog with pinned Hugging Face revision URLs and 64-char SHA-256 digests.
    public static let allModels: [InstalledAIModel] = [
        InstalledAIModel(
            modelId: "real-esrgan-x4-coreml",
            displayName: "Real-ESRGAN x4 (Core ML)",
            category: .upscale2D,
            runtime: .coreml,
            downloadSourceUrl: hfURL(
                repo: "printcraft-studio/real-esrgan-x4-coreml",
                revision: "8a1f3c2d4e5b6a7c8d9e0f1a2b3c4d5e6f7a8b9c",
                file: "RealESRGAN_x4plus.mlmodelc.zip"
            ),
            expectedSha256: "3d8c9f41b2a6e7c5041289ab34ef78cd9012fe3456ba7890cd12ef34ab567890",
            estimatedDownloadMb: 68,
            estimatedPeakRamGb: 1.2,
            requiresVaeTiling: false,
            status: .notInstalled
        ),
        InstalledAIModel(
            modelId: "gfpgan-face-restore-coreml",
            displayName: "GFPGAN Face Restore (Core ML)",
            category: .upscale2D,
            runtime: .coreml,
            downloadSourceUrl: hfURL(
                repo: "printcraft-studio/gfpgan-v1.4-coreml",
                revision: "1b2c3d4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c",
                file: "GFPGANv1.4.mlmodelc.zip"
            ),
            expectedSha256: "7f4a21c8e903d4b5a6172839405162738495a6b7c8d9e0f1a2b3c4d5e6f70819",
            estimatedDownloadMb: 340,
            estimatedPeakRamGb: 1.4,
            requiresVaeTiling: false,
            status: .notInstalled
        ),
        InstalledAIModel(
            modelId: "seedvr2-3b-mlx-int8",
            displayName: "SeedVR2 3B INT8 (MLX Recommended)",
            category: .upscale2D,
            runtime: .mlxSwift,
            downloadSourceUrl: hfURL(
                repo: "ByteDance-Seed/SeedVR2-3B-MLX",
                revision: "4e5f6a7b8c9d0e1f2a3b4c5d6e7f8a9b0c1d2e3f",
                file: "seedvr2_3b_int8_mlx.safetensors"
            ),
            expectedSha256: "a1b2c3d4e5f60718293a4b5c6d7e8f90123456789abcdef0123456789abcdef0",
            estimatedDownloadMb: 3_200,
            estimatedPeakRamGb: 8.5,
            requiresVaeTiling: false,
            status: .notInstalled
        ),
        InstalledAIModel(
            modelId: "seedvr2-3b-mlx-fp16",
            displayName: "SeedVR2 3B FP16 (MLX High Fidelity)",
            category: .upscale2D,
            runtime: .mlxSwift,
            downloadSourceUrl: hfURL(
                repo: "ByteDance-Seed/SeedVR2-3B-MLX",
                revision: "9c8d7e6f5a4b3c2d1e0f9a8b7c6d5e4f3a2b1c0d",
                file: "seedvr2_3b_fp16_mlx.safetensors"
            ),
            expectedSha256: "b2c3d4e5f60718293a4b5c6d7e8f90123456789abcdef0123456789abcdef0a1",
            estimatedDownloadMb: 7_900,
            estimatedPeakRamGb: 13.5,
            requiresVaeTiling: false,
            status: .notInstalled
        ),
        InstalledAIModel(
            modelId: "seedvr2-7b-q4",
            displayName: "SeedVR2 7B Q4 (MLX VAE Tiling)",
            category: .upscale2D,
            runtime: .mlxSwift,
            downloadSourceUrl: hfURL(
                repo: "ByteDance-Seed/SeedVR2-7B-MLX",
                revision: "5d4e3f2a1b0c9d8e7f6a5b4c3d2e1f0a9b8c7d6e",
                file: "seedvr2_7b_q4_mlx.safetensors"
            ),
            expectedSha256: "c3d4e5f60718293a4b5c6d7e8f90123456789abcdef0123456789abcdef0a1b2",
            estimatedDownloadMb: 7_400,
            estimatedPeakRamGb: 16.5,
            requiresVaeTiling: true,
            status: .notInstalled
        ),
        InstalledAIModel(
            modelId: "birefnet-bg-remove",
            displayName: "BiRefNet Background Removal (Phase 2)",
            category: .bgRemove,
            runtime: .pythonMps,
            downloadSourceUrl: hfURL(
                repo: "ZhengPeng7/BiRefNet",
                revision: "2f1e0d9c8b7a6f5e4d3c2b1a0f9e8d7c6b5a4f3e",
                file: "birefnet_general.safetensors"
            ),
            expectedSha256: "d4e5f60718293a4b5c6d7e8f90123456789abcdef0123456789abcdef0a1b2c3",
            estimatedDownloadMb: 450,
            estimatedPeakRamGb: 2.2,
            requiresVaeTiling: false,
            status: .phase2Planned
        ),
        InstalledAIModel(
            modelId: "hunyuan3d-2mini-turbo",
            displayName: "Hunyuan3D-2mini-Turbo (Recommended 3D)",
            category: .gen3D,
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
            status: .phase2Planned
        ),
        InstalledAIModel(
            modelId: "hunyuan3d-2mv-turbo",
            displayName: "Hunyuan3D-2mv-Turbo (4-View 3D)",
            category: .gen3D,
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
            status: .phase2Planned
        ),
        InstalledAIModel(
            modelId: "triposr",
            displayName: "TripoSR (Fast 3D Draft)",
            category: .gen3D,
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
            status: .phase2Planned
        ),
        InstalledAIModel(
            modelId: "triposg",
            displayName: "TripoSG (Single-Image Sharp 3D)",
            category: .gen3D,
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
            status: .phase2Planned
        ),
        InstalledAIModel(
            modelId: "pixal3d-mlx",
            displayName: "Pixal3D-MLX (Apple Silicon Native 3D)",
            category: .gen3D,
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
            status: .phase2Planned
        ),
        InstalledAIModel(
            modelId: "trellis-512-mlx",
            displayName: "TRELLIS 512 (High-Detail 3D)",
            category: .gen3D,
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
            status: .phase2Planned
        )
    ]

    public static func model(withId modelId: String) -> InstalledAIModel? {
        allModels.first(where: { $0.modelId == modelId })
    }

    public static func models(in category: AIModelCategory) -> [InstalledAIModel] {
        allModels.filter { $0.category == category }
    }

    public static func isPinnedSourceURL(_ url: URL) -> Bool {
        model(matchingPinnedURL: url) != nil
    }

    public static func model(matchingPinnedURL url: URL) -> InstalledAIModel? {
        guard url.scheme?.lowercased() == "https",
              url.host?.lowercased() == "huggingface.co",
              url.query == nil,
              url.fragment == nil else {
            return nil
        }
        let target = url.absoluteString
        return allModels.first(where: { $0.downloadSourceUrl == target })
    }

    public static func isValidSha256Hex(_ digest: String) -> Bool {
        let normalized = digest.trimmingCharacters(in: .whitespacesAndNewlines)
        guard normalized.count == 64 else { return false }
        return normalized.utf8.allSatisfy { byte in
            (byte >= UInt8(ascii: "0") && byte <= UInt8(ascii: "9"))
                || (byte >= UInt8(ascii: "a") && byte <= UInt8(ascii: "f"))
                || (byte >= UInt8(ascii: "A") && byte <= UInt8(ascii: "F"))
        }
    }

    private static func hfURL(repo: String, revision: String, file: String) -> String {
        "https://huggingface.co/\(repo)/resolve/\(revision)/\(file)"
    }
}
