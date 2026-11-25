import SwiftUI
import DocForgeKit

public struct PDFSecurityView: View {
    @EnvironmentObject var navState: AppNavigationState
    @StateObject private var viewModel = PDFViewModel()
    @State private var mode: SecurityTab = .protect

    enum SecurityTab {
        case protect
        case unlock
    }

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Header
                HStack(spacing: 12) {
                    Image(systemName: "lock.fill")
                        .font(.title)
                        .foregroundColor(.red)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Protect & Unlock PDF")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("Encrypt documents with password protection or remove protection.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }

                if viewModel.selectedFiles.isEmpty {
                    FileDropTarget(onDrop: viewModel.addFiles) {
                        VStack(spacing: 14) {
                            Image(systemName: "arrow.down.doc")
                                .font(.system(size: 32))
                                .foregroundColor(.secondary)
                            Text("Drop a PDF file to Protect or Unlock")
                                .font(.headline)
                            FilePickerButton(
                                title: "Select PDF...",
                                iconName: "doc.fill",
                                allowedContentTypes: [.pdf],
                                allowsMultipleSelection: false,
                                onFilesSelected: viewModel.addFiles
                            )
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 32)
                        .background(
                            RoundedRectangle(cornerRadius: 14)
                                .fill(Color(nsColor: .controlBackgroundColor).opacity(0.6))
                        )
                    }
                } else if let file = viewModel.selectedFiles.first {
                    // Document Card
                    HStack(spacing: 14) {
                        Image(systemName: viewModel.isDocumentLocked ? "lock.fill" : "lock.open.fill")
                            .font(.title)
                            .foregroundColor(viewModel.isDocumentLocked ? .orange : .green)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(file.name)
                                .font(.headline)
                            Text(viewModel.isDocumentLocked ? "Document is Password Protected" : "Document is Unencrypted")
                                .font(.caption)
                                .foregroundColor(viewModel.isDocumentLocked ? .orange : .secondary)
                        }
                        Spacer()
                        Button("Change File") {
                            viewModel.selectedFiles.removeAll()
                            viewModel.outputURL = nil
                            viewModel.passwordInput = ""
                        }
                        .buttonStyle(.bordered)
                        .controlSize(.small)
                    }
                    .padding(16)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))

                    // Tab Picker
                    Picker("Mode", selection: $mode) {
                        Text("Protect PDF").tag(SecurityTab.protect)
                        Text("Remove Password").tag(SecurityTab.unlock)
                    }
                    .pickerStyle(.segmented)
                    .frame(maxWidth: 300)

                    VStack(alignment: .leading, spacing: 14) {
                        if mode == .protect {
                            Text("Set Password to Protect PDF")
                                .font(.headline)
                            SecureField("Enter new password", text: $viewModel.passwordInput)
                                .textFieldStyle(.roundedBorder)
                                .frame(maxWidth: 350)

                            Button(action: viewModel.executeProtect) {
                                Label("Encrypt & Save PDF", systemImage: "lock.shield.fill")
                                    .frame(minWidth: 160)
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                            .disabled(viewModel.passwordInput.isEmpty)
                        } else {
                            Text("Enter Password to Unlock")
                                .font(.headline)
                            SecureField("Enter existing password", text: $viewModel.passwordInput)
                                .textFieldStyle(.roundedBorder)
                                .frame(maxWidth: 350)

                            Button(action: viewModel.executeUnlock) {
                                Label("Unlock & Save Decrypted", systemImage: "lock.open.fill")
                                    .frame(minWidth: 160)
                            }
                            .buttonStyle(.borderedProminent)
                            .controlSize(.large)
                            .disabled(viewModel.passwordInput.isEmpty)
                        }
                    }
                    .padding(20)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))

                    // Result Card
                    if let outputURL = viewModel.outputURL {
                        ResultActionCard(outputURL: outputURL) {
                            viewModel.outputURL = nil
                        }
                    }
                }
            }
            .padding(32)
        }
        .overlay(ProgressOverlay(status: viewModel.status))
        .onAppear {
            if !navState.droppedFilesForAction.isEmpty {
                viewModel.addFiles(navState.droppedFilesForAction)
                navState.droppedFilesForAction.removeAll()
            }
        }
    }
}

