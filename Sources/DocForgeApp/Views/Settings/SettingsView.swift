import SwiftUI
import DocForgeKit

public struct SettingsView: View {
    @StateObject private var viewModel = SettingsViewModel()

    public init() {}

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                // Header
                HStack(spacing: 12) {
                    Image(systemName: "gearshape.fill")
                        .font(.title)
                        .foregroundColor(.secondary)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Settings & Preferences")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("Manage output directories, dependencies, appearance, and concurrency.")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                }

                // General Settings Card
                VStack(alignment: .leading, spacing: 18) {
                    Text("General")
                        .font(.headline)

                    // Output Directory
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Default Output Folder")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        HStack {
                            Text(viewModel.outputDirectory.path)
                                .font(.system(.body, design: .monospaced))
                                .lineLimit(1)
                                .foregroundColor(.primary)
                            Spacer()
                            Button("Choose Folder...", action: viewModel.pickOutputDirectory)
                                .buttonStyle(.bordered)
                        }
                    }

                    Divider()

                    // Concurrency
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("Concurrent Processing Limit: \(viewModel.maxConcurrency) threads")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                            Spacer()
                        }

                        Slider(
                            value: Binding<Double>(
                                get: { Double(viewModel.maxConcurrency) },
                                set: { viewModel.updateConcurrency(Int($0)) }
                            ),
                            in: 1...8,
                            step: 1
                        )
                    }
                }
                .padding(20)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))

                // LibreOffice Engine Card
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Image(systemName: "briefcase.fill")
                            .foregroundColor(.blue)
                        Text("LibreOffice Integration")
                            .font(.headline)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Detected Binary:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(viewModel.libreOfficePath)
                            .font(.system(.caption, design: .monospaced))
                            .lineLimit(1)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Version:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(viewModel.libreOfficeVersion)
                            .font(.system(.caption, design: .monospaced))
                            .lineLimit(1)
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Custom LibreOffice Executable Path (Optional):")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        HStack {
                            TextField("/Applications/LibreOffice.app/Contents/MacOS/soffice", text: $viewModel.customPathText)
                                .textFieldStyle(.roundedBorder)
                            Button("Save Path", action: viewModel.saveCustomLibreOfficePath)
                                .buttonStyle(.bordered)
                        }
                    }
                }
                .padding(20)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))

                // Privacy & Storage Card
                VStack(alignment: .leading, spacing: 18) {
                    HStack {
                        Image(systemName: "lock.shield.fill")
                            .foregroundColor(.green)
                        Text("Offline Privacy Guarantee")
                            .font(.headline)
                    }

                    Text("DocForge processes 100% of documents locally on your Mac. No files, text, images, or metadata are ever uploaded to cloud servers or transmitted over the internet.")
                        .font(.subheadline)
                        .foregroundColor(.secondary)

                    Divider()

                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Temporary Workspace Files")
                                .font(.subheadline)
                            if let msg = viewModel.cacheCleanedMessage {
                                Text(msg)
                                    .font(.caption)
                                    .foregroundColor(.green)
                            } else {
                                Text("Clean up session cache and temporary conversion files.")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }

                        Spacer()

                        Button("Clear Temporary Files", action: viewModel.cleanupCache)
                            .buttonStyle(.bordered)
                    }
                }
                .padding(20)
                .background(RoundedRectangle(cornerRadius: 12).fill(Color(nsColor: .controlBackgroundColor)))
            }
            .padding(32)
        }
    }
}

