//
//  UnzipViewModel.swift
//  ZipDemo
//
//  Created by Nihar Dudhat on 28/10/25.
//

// UnzipViewModel.swift
import Foundation
import ZipArchive

final class UnzipViewModel: NSObject, ObservableObject, SSZipArchiveDelegate {
    
    @Published var zipURL: URL?
    @Published var destinationURL: URL?

    // UI state
    @Published var progress: Double = 0
    @Published var isUnzipping: Bool = false
    @Published var status: String?
    @Published var showProgressUI: Bool = false
    @Published var extractedFiles: [URL] = []

    func unzip() {
        extractedFiles = []

        guard let zipURL, let destFolderURL = destinationURL else {
            status = "Pick a ZIP and a destination folder first"
            showProgressUI = false
            return
        }

        // Create output subfolder named after the zip (inside selected destination)
        let outDir = destFolderURL
            .appendingPathComponent(zipURL.deletingPathExtension().lastPathComponent, isDirectory: true)

        // Keep destination scope active across unzip + enumeration
        let destAccessGranted = destFolderURL.startAccessingSecurityScopedResource()

        do {
            try FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
        } catch {
            status = "Failed to create output: \(error.localizedDescription)"
            if destAccessGranted { destFolderURL.stopAccessingSecurityScopedResource() }
            return
        }

    
        let stagedZip: URL
        do {
            stagedZip = try stageZipToTemp(from: zipURL)
        } catch {
            status = "Failed to prepare ZIP: \(error.localizedDescription)"
            if destAccessGranted { destFolderURL.stopAccessingSecurityScopedResource() }
            return
        }

        isUnzipping = true
        progress = 0
        status = "Unzipping…"
        showProgressUI = true

        
        DispatchQueue.global(qos: .userInitiated).async {
            SSZipArchive.unzipFile(
                atPath: stagedZip.path,
                toDestination: outDir.path,
                preserveAttributes: false,
                overwrite: true,
                nestedZipLevel: 0,
                password: nil,
                error: nil,
                delegate: self,
                progressHandler: { entry, zipInfo, entryNumber, total in
                    
                },
                completionHandler: { path, succeeded, error in
                    // Clean up staged file
                    try? FileManager.default.removeItem(at: stagedZip)

                    DispatchQueue.main.async {
                        self.isUnzipping = false
                        if succeeded {
                            self.status = "Done"
                            self.progress = 1.0
                            
                            self.refreshExtractedFiles(at: outDir) {
                                self.showProgressUI = false
                                if destAccessGranted { destFolderURL.stopAccessingSecurityScopedResource() }
                            }
                        } else {
                            self.status = "Failed: \(error?.localizedDescription ?? "Unknown error")"
                            if destAccessGranted { destFolderURL.stopAccessingSecurityScopedResource() }
                            // self.showProgressUI = false // uncomment to auto-hide on failure
                        }
                    }
                }
            )
        }
    }

    // MARK: - SSZipArchiveDelegate (byte-level progress)
    func zipArchiveProgressEvent(_ loaded: UInt64, total: UInt64) {
        // Continuous fraction: updates while large entries stream
        let frac = total > 0 ? Double(loaded) / Double(total) : 0
        DispatchQueue.main.async {
            self.progress = frac
        }
    }

    private func stageZipToTemp(from pickedURL: URL) throws -> URL {
        let fm = FileManager.default
        let tempZip = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString).appendingPathExtension("zip")

        let access = pickedURL.startAccessingSecurityScopedResource()
        defer { if access { pickedURL.stopAccessingSecurityScopedResource() } }

        var coordError: NSError? = nil
        var copyError: Error? = nil

        let coordinator = NSFileCoordinator()
        coordinator.coordinate(readingItemAt: pickedURL, options: .withoutChanges, error: &coordError) { readableURL in
            do {
                if fm.fileExists(atPath: tempZip.path) { try fm.removeItem(at: tempZip) }
                try fm.copyItem(at: readableURL, to: tempZip)
            } catch {
                copyError = error
            }
        }

        if let copyError { throw copyError }
        if let coordError { throw coordError }
        return tempZip
    }

    private func refreshExtractedFiles(at dir: URL, completion: @escaping () -> Void) {
        let keys: [URLResourceKey] = [.isDirectoryKey]
        DispatchQueue.global(qos: .utility).async {
            var files: [URL] = []
            if let e = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles]) {
                for case let url as URL in e {
                    if let v = try? url.resourceValues(forKeys: Set(keys)), v.isDirectory != true {
                        files.append(url)
                    }
                }
            }
            let sorted = files.sorted { $0.lastPathComponent.lowercased() < $1.lastPathComponent.lowercased() }
            DispatchQueue.main.async {
                self.extractedFiles = sorted
                completion()
            }
        }
    }
}
