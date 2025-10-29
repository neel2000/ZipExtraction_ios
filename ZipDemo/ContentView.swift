//
//  ContentView.swift
//  ZipDemo
//
//  Created by Nihar Dudhat on 28/10/25.
//

// ContentView.swift
import SwiftUI
import UniformTypeIdentifiers
import ZipArchive
import UIKit

private enum ImportKind { case zip, folder }

struct ContentView: View {
    @StateObject private var vm = UnzipViewModel()
    @State private var showImporter = false
    @State private var importKind: ImportKind = .zip
    
    var body: some View {
        NavigationView {
            ZStack {
                LinearGradient(colors: [Color.indigo, Color.purple, Color.blue],
                               startPoint: .topLeading, endPoint: .bottomTrailing)
                .ignoresSafeArea()
                
                ScrollView {
                    VStack(spacing: 20) {
                        // Header
                        VStack(spacing: 8) {
                            Image(systemName: "archivebox.fill").font(.system(size: 44, weight: .semibold)).foregroundStyle(.white.opacity(0.9))
                            Text("ZIP Extractor").font(.largeTitle.bold()).foregroundStyle(.white)
                        }
                        
                        // Actions
                        VStack(alignment: .leading, spacing: 16) {
                            Text("Actions").font(.headline).foregroundStyle(.secondary)
                            VStack(spacing: 12) {
                                Button { importKind = .zip; showImporter = true; vm.showProgressUI = false } label: {
                                    Label("Pick ZIP", systemImage: "doc.zipper").frame(maxWidth: .infinity)
                                }.buttonStyle(.borderedProminent).tint(.indigo).controlSize(.large)
                                
                                Button { importKind = .folder; showImporter = true; vm.showProgressUI = false } label: {
                                    Label("Pick Destination Folder", systemImage: "folder.fill").frame(maxWidth: .infinity)
                                }.buttonStyle(.borderedProminent).tint(.purple).controlSize(.large)
                            }
                            Button { vm.unzip() } label: {
                                Label("Extract", systemImage: "arrow.down.circle.fill").frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent).tint(.blue).controlSize(.large)
                            .disabled(vm.zipURL == nil || vm.destinationURL == nil || vm.isUnzipping)
                            .opacity(vm.zipURL == nil || vm.destinationURL == nil ? 0.7 : 1)
                        }
                        .padding(20)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay { RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(.white.opacity(0.2)) }
                        .padding(.horizontal)
                        
                        // Selection
                        VStack(alignment: .leading, spacing: 12) {
                            Text("Selection").font(.headline).foregroundStyle(.secondary)
                            VStack(alignment: .leading, spacing: 8) {
                                HStack(spacing: 8) {
                                    Image(systemName: "doc.zipper").foregroundStyle(.secondary)
                                    Text(vm.zipURL?.lastPathComponent ?? "No ZIP selected")
                                        .lineLimit(nil)
                                        .fixedSize(horizontal: false, vertical: true)
                                        .textSelection(.enabled)
                                }
                                HStack(spacing: 8) {
                                    Image(systemName: "folder.fill").foregroundStyle(.secondary)
                                    Text(vm.destinationURL?.path ?? "No destination folder selected")
                                      /*  .font(.body.monospaced())         */
                                        .lineLimit(nil)
                                        .fixedSize(horizontal: false, vertical: true)
                                        .textSelection(.enabled)
                                }

                            }
                        }
                        .padding(20)
                        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        .overlay { RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(.white.opacity(0.2)) }
                        .padding(.horizontal)
                        
                        // Progress (only after tapping Extract)
                        if vm.showProgressUI {
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Progress").font(.headline).foregroundStyle(.secondary)
                                VStack(alignment: .leading, spacing: 10) {
                                    ProgressView(value: vm.progress).tint(.blue)
                                    HStack {
                                        Text(String(format: "%.0f%%", vm.progress * 100)).font(.subheadline.monospacedDigit())
                                        Spacer()
                                        if vm.isUnzipping {
                                            Label("Unzipping…", systemImage: "bolt.fill").foregroundStyle(.blue)
                                        } else if vm.status == "Done" {
                                            Label("Completed", systemImage: "checkmark.seal.fill").foregroundStyle(.green)
                                        } else if (vm.status ?? "").hasPrefix("Failed") {
                                            Label("Failed", systemImage: "xmark.octagon.fill").foregroundStyle(.red)
                                        }
                                    }
                                }
                                if let status = vm.status, !status.isEmpty {
                                    Text(status).font(.footnote).foregroundStyle(.secondary).textSelection(.enabled)
                                }
                            }
                            .padding(20)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .overlay { RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(.white.opacity(0.2)) }
                            .padding(.horizontal)
                        }
                        
                        // Extracted files list (visible after success)
                        if !vm.extractedFiles.isEmpty {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Extracted Files (\(vm.extractedFiles.count))").font(.headline).foregroundStyle(.secondary)
                                VStack(alignment: .leading, spacing: 8) {
                                    ForEach(vm.extractedFiles, id: \.self) { url in
                                        HStack(spacing: 8) {
                                            Image(systemName: "doc.text.fill").foregroundStyle(.secondary)
                                            Text(url.lastPathComponent).lineLimit(1)
                                        }
                                        .frame(maxWidth: .infinity, alignment: .leading)
                                        .padding(10)
                                        .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                                    }
                                }
                            }
                            .padding(20)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            .overlay { RoundedRectangle(cornerRadius: 20, style: .continuous).strokeBorder(.white.opacity(0.2)) }
                            .padding(.horizontal)
                        }
                        
                        Spacer(minLength: 24)
                    }
                }
            }
//            .navigationBarTitleDisplayMode(.inline)
//            .toolbar {
//                ToolbarItem(placement: .principal) {
//                    Text("ZIP Extract Demo").font(.headline.weight(.semibold)).foregroundStyle(.white.opacity(0.95))
//                }
//            }
//            .fileImporter(
//                isPresented: $showImporter,
//                allowedContentTypes: importKind == .zip ? [UTType.zip] : [UTType.folder],
//                allowsMultipleSelection: false
//            ) { result in
//                switch result {
//                case .success(let urls):
//                    guard let url = urls.first else { return }
//                    switch importKind {
//                    case .zip:
//                        vm.zipURL = url
//                        vm.status = "ZIP selected: \(url.lastPathComponent)"
//                        vm.progress = 0
//                        vm.isUnzipping = false
//                        vm.showProgressUI = false
//                        vm.extractedFiles = []
//                    case .folder:
//                        vm.destinationURL = url
//                        vm.status = "Destination selected"
//                        vm.isUnzipping = false
//                        vm.showProgressUI = false
//                        vm.extractedFiles = []
//                    }
//                case .failure(let error):
//                    vm.status = "Picker error: \(error.localizedDescription)"
//                    vm.showProgressUI = false
//                }
//            }
            .sheet(isPresented: $showImporter) {
                CustomDocumentPicker(
                    allowedContentTypes: importKind == .zip ? [UTType.zip] : [UTType.folder],
                    allowsMultipleSelection: false,
                    onPick: { url in
                        switch importKind {
                        case .zip:
                            vm.zipURL = url
                            vm.status = "ZIP selected: \(url.lastPathComponent)"
                            vm.progress = 0
                            vm.isUnzipping = false
                            vm.showProgressUI = false
                            vm.extractedFiles = []
                        case .folder:
                            vm.destinationURL = url
                            vm.status = "Destination selected"
                            vm.isUnzipping = false
                            vm.showProgressUI = false
                            vm.extractedFiles = []
                        }
                        showImporter = false
                    },
                    onCancel: {
                        vm.status = "Picker cancelled"
                        showImporter = false
                    }
                )
            }
        }
    }
}

#Preview {
    ContentView()
}

struct CustomDocumentPicker: UIViewControllerRepresentable {
    var allowedContentTypes: [UTType]
    var allowsMultipleSelection: Bool
    var onPick: (URL) -> Void
    var onCancel: () -> Void
    
    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }
    
    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: allowedContentTypes)
        picker.allowsMultipleSelection = allowsMultipleSelection
        picker.delegate = context.coordinator
        
        // 🔒 Prevent swipe-down dismissal
        picker.isModalInPresentation = true
        picker.modalPresentationStyle = .formSheet
        
        return picker
    }
    
    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}
    
    class Coordinator: NSObject, UIDocumentPickerDelegate {
        let parent: CustomDocumentPicker
        
        init(_ parent: CustomDocumentPicker) {
            self.parent = parent
        }
        
        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            guard let url = urls.first else { return }
            parent.onPick(url)
        }
        
        func documentPickerWasCancelled(_ controller: UIDocumentPickerViewController) {
            parent.onCancel()
        }
    }
}
