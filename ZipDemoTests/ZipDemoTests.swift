//
//  ZipDemoTests.swift
//  ZipDemoTests
//
//  Created by Nihar Dudhat on 28/10/25.
//

import XCTest
@testable import ZipDemo
import ZipArchive

final class ZipDemoTests: XCTestCase {

    func testExtractSampleZip_recursivelyFindsFiles() throws {
        // 1) Locate the ZIP in the TEST bundle (not Bundle.main)
        let bundle = Bundle(for: type(of: self))
        guard let zipURL = bundle.url(forResource: "sample", withExtension: "zip") else {
            XCTFail("Missing samplezip.zip in ZipDemoTests bundle Copy Bundle Resources")
            return
        }

        // 2) Create a unique temp destination
        let fm = FileManager.default
        let dest = fm.temporaryDirectory
            .appendingPathComponent("ZipDemoTests-\(UUID().uuidString)", isDirectory: true)
        try fm.createDirectory(at: dest, withIntermediateDirectories: true)

        // 3) Unzip (path, not absoluteString)
        let ok = SSZipArchive.unzipFile(atPath: zipURL.path, toDestination: dest.path)
        XCTAssertTrue(ok, "Unzip should succeed")

        // 4) Recursively collect all non-directory files
        var files: [URL] = []
        let keys: [URLResourceKey] = [.isDirectoryKey]
        if let e = fm.enumerator(at: dest, includingPropertiesForKeys: keys, options: [.skipsHiddenFiles]) {
            for case let url as URL in e {
                if let v = try? url.resourceValues(forKeys: Set(keys)), v.isDirectory != true {
                    files.append(url)
                }
            }
        }

        // 5) Assert
        XCTAssertFalse(files.isEmpty, "Expected at least one extracted file, got none")
    }
}
