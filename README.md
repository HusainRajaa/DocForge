# DocForge – Native macOS Document Toolkit

**DocForge** is a native, offline macOS document toolkit designed as a local alternative to cloud-based utilities like Smallpdf and iLovePDF.

Built with **Swift, SwiftUI, AppKit, PDFKit, Core Graphics, Core Image, Vision Framework, and LibreOffice**, DocForge performs all PDF manipulations, Office conversions, image processing, and OCR locally on your Mac with zero cloud dependencies and absolute privacy.

---

## Key Highlights

- **100% Local & Offline**: No cloud APIs, no network telemetry, and no document uploads.
- **Pure Native macOS**: Built using SwiftUI and AppKit with macOS 13+ design guidelines, SF Symbols, and system materials.
- **Lightweight Standalone Binary**: Fast native Mach-O executable without Electron or web bloat.
- **Modular Conversion Engine**: Extensible `DocumentConverter` protocol architecture coordinated by a unified `ConversionRegistry` and `ConversionService`.
- **Interactive PDF Page Organizer**: Visual grid with live page thumbnails, drag-to-reorder, rotation, page extraction, deletion, duplication, and full-page preview.
- **Concurrent Batch Processing**: Mass convert, compress, or OCR dozens of files simultaneously with progress tracking, queue controls, and cancellation.
- **Built-in Apple Vision OCR**: Offline printed and handwritten text recognition, live editable text workspace, and Searchable PDF generation with embedded invisible text layers.
- **LibreOffice Headless Engine**: Isolated-profile headless CLI wrapper for Word (DOCX/DOC/ODT), PowerPoint (PPTX/ODP), and Excel (XLSX/ODS/CSV) conversions.

---

## Technology Stack

| Layer | Framework / Technology | Purpose |
|---|---|---|
| **Language** | Swift 5.9 / 6.0 | Modern typed language with Swift Concurrency (`async`/`await`, `TaskGroup`) |
| **User Interface** | SwiftUI + AppKit | Native macOS windows, `NavigationSplitView`, controls, drop zones, sheets |
| **PDF Manipulation** | PDFKit & Core Graphics | Merge, split, page organizer, compression, watermark, numbering, passwords |
| **Image Processing** | Core Graphics, ImageIO, Core Image | Format conversion (PNG, JPG, HEIC, WEBP, TIFF, BMP), resize, compress, crop |
| **OCR & AI** | Apple Vision Framework | Offline optical character recognition, bounding boxes, Searchable PDF creation |
| **Office Conversions** | Headless LibreOffice CLI | DOCX, PPTX, XLSX to PDF and cross-format document processing |
| **Web & Text** | WebKit & Core Text | HTML-to-PDF rendering, Markdown-to-PDF, formatted text pagination |

---

## Architecture Overview

DocForge employs a decoupled MVVM and modular service architecture:

```
DocForge/
├── Sources/
│   ├── DocForgeKit/               # Core Framework (Independent of UI)
│   │   ├── Models/                # DocumentFormat, DocumentFile, ToolDefinition, Options
│   │   ├── Engines/               # Conversion & Processing Engines
│   │   │   ├── DocumentConverter  # Unified Converter Protocol & Error types
│   │   │   ├── PDFEngine/         # PDF merging, splitting, compress, watermark, security
│   │   │   ├── OfficeEngine/      # LibreOffice CLI wrapper with profile isolation
│   │   │   ├── ImageEngine/       # ImageToPDF, ImageOptimizer (format, resize, rotate)
│   │   │   ├── OCREngine/         # Apple Vision OCR & Searchable PDF builder
│   │   │   └── TextEngine/        # WebKit HTML-to-PDF & Markdown converter
│   │   ├── Services/              # Services Layer
│   │   │   ├── ConversionRegistry # Auto-discovers suitable engine for format pairs
│   │   │   ├── ConversionService  # UI-facing gateway for all conversions
│   │   │   ├── BatchProcessing    # Queue, TaskGroup concurrency, progress observer
│   │   │   ├── DependencyManager  # LibreOffice discovery & version diagnostics
│   │   │   ├── FileManagerService # Non-conflicting names, open, reveal in Finder
│   │   │   ├── HistoryService     # Persistent recent conversions log
│   │   │   └── SettingsService    # App preferences, concurrency, custom paths
│   │   └── Utilities/             # FileTypeHelper (UTI + magic bytes sniffing)
│   │
│   └── DocForgeApp/               # SwiftUI Native macOS Application
│       ├── App/                   # DocForgeApp (@main), AppDelegate
│       ├── ViewModels/            # Dashboard, PDF, Organizer, Office, Image, OCR, Batch
│       └── Views/                 # Sidebar, Dashboard, PDFTools, OfficeTools, OCR, Batch
│
└── Tests/
    └── DocForgeTestRunner/        # Standalone native automated verification suite
```

### The `DocumentConverter` Protocol

All document converters implement the `DocumentConverter` protocol:

```swift
public protocol DocumentConverter: Sendable {
    var engineName: String { get }
    var supportedInputFormats: [DocumentFormat] { get }
    var supportedOutputFormats: [DocumentFormat] { get }
    func canConvert(from input: DocumentFormat, to output: DocumentFormat) -> Bool
    func convert(input: URL, output: URL, progressHandler: (@Sendable (Double) -> Void)?) async throws -> URL
}
```

The UI communicates exclusively with `ConversionService`, which consults `ConversionRegistry` to discover the appropriate engine, handles temporary directories, writes outputs without overwriting originals, and logs operations into `HistoryService`.

---

## Features

### 1. PDF Tools
- **Merge PDF**: Combine multiple PDFs in any custom order with live page count summaries.
- **Split PDF**: Separate documents by single pages, custom ranges (e.g. `1-3, 5, 8-10`), or fixed page chunks.
- **Visual Page Organizer**: Interactive thumbnail grid for each page:
  - Drag and drop or arrow buttons to reorder pages.
  - Rotate individual pages or rotate all pages (90°, 180°, 270°).
  - Delete selected pages or duplicate pages.
  - Insert blank pages anywhere or auto-detect and remove blank pages.
  - Extract selected pages directly to a new PDF.
  - Preview any page in a full-screen sheet.
- **Compress PDF**: Multi-level compression presets (Balanced, Maximum Quality, Smallest Size) with image downsampling and structural optimization.
- **Watermark & Page Numbers**:
  - Custom text watermarks with angle, font size, color, and opacity controls.
  - Header & footer text overlay.
  - Page numbering with customizable formats (`Page {n} of {total}`) and positions.
- **Password Protect & Unlock**: AES password encryption and safe decryption for password-known files.
- **Edit Metadata**: Inspect and update Title, Author, Subject, and Keywords.
- **Compare PDFs**: Side-by-side comparison identifying page count discrepancies and textual modifications.
- **PDF to Images**: High-resolution rendering of PDF pages to PNG, JPEG, or TIFF at up to 300 DPI.

### 2. Office Document Tools
- **Word to PDF**: Convert DOCX, DOC, ODT, and RTF to PDF locally.
- **PowerPoint to PDF**: Convert PPTX, PPT, and ODP slides to PDF or images.
- **Excel to PDF & CSV**: Convert XLSX, XLS, and ODS spreadsheets to PDF tables or delimited CSV.
- **Cross-Conversions**: DOCX to HTML, DOCX to TXT, XLSX to CSV.

### 3. Image Conversion Tools
- **Images to PDF**: Convert single or multiple images (PNG, JPG, HEIC, WEBP, TIFF, BMP) into a PDF:
  - Presets: A4, US Letter, A3, or Fit to Image.
  - Orientation: Auto (matches image aspect ratio), Portrait, or Landscape.
  - Margins: None (0 pt), Small (18 pt), Normal (36 pt), Large (54 pt).
  - Image Placement: Fit (proportional), Fill (crop to bounds), or Stretch.
  - Image Quality: 10% to 100%.
- **Format Converter**: Convert between PNG, JPG, HEIC, WEBP, and TIFF.
- **Image Optimizer**: Resize with aspect ratio lock, rotate by 90° intervals, compress file size.
- **Metadata Inspector**: Read dimensions, color space, DPI, and EXIF properties.

### 4. OCR & Text Extraction (Apple Vision AI)
- **Offline Text Recognition**: Recognizes printed and handwritten text using Apple's Vision framework.
- **Interactive Workspace**: View document preview side-by-side with recognized text in an editable text editor.
- **Searchable PDF Generator**: Converts scanned documents and photos into searchable PDFs by embedding an invisible selectable text layer aligned to OCR bounding boxes.
- **Export Options**: Copy to clipboard, export as plain text (`.txt`), or export as Searchable PDF.

### 5. Batch Processing System
- Queue dozens of files of mixed formats.
- Apply operations: Convert to PDF, Compress PDF, Extract Text, OCR, or Combine Images.
- Adjustable concurrency (1 to 16 threads, configured in Settings).
- Real-time progress observation, per-item status badges, retry for failed items, and direct Reveal in Finder actions.

---

## Supported Conversion Matrix

| Input Format | Target Formats | Engine |
|---|---|---|
| **PDF** (`.pdf`) | PNG, JPEG, TIFF, TXT, Compressed PDF, Encrypted PDF, Searchable PDF | PDFEngine / OCREngine |
| **Word** (`.docx`, `.doc`, `.odt`, `.rtf`) | PDF, HTML, TXT, RTF, DOCX | OfficeEngine (LibreOffice) |
| **PowerPoint** (`.pptx`, `.ppt`, `.odp`) | PDF, HTML, TXT | OfficeEngine (LibreOffice) |
| **Excel** (`.xlsx`, `.xls`, `.ods`, `.csv`) | PDF, CSV, XLSX | OfficeEngine (LibreOffice) |
| **Images** (`.png`, `.jpg`, `.jpeg`, `.heic`, `.webp`, `.tiff`, `.bmp`) | PDF, PNG, JPG, HEIC, TIFF, TXT (OCR) | ImageEngine / OCREngine |
| **Text & Web** (`.txt`, `.rtf`, `.html`, `.md`) | PDF, HTML, TXT | TextEngine (WebKit) |

---

## LibreOffice Integration & Dependency Strategy

DocForge integrates headless LibreOffice for Microsoft Office document conversions.

### Execution Safeguards
1. **Automated Path Discovery**: Checks standard locations:
   - `/Applications/LibreOffice.app/Contents/MacOS/soffice`
   - `~/Applications/LibreOffice.app/Contents/MacOS/soffice`
   - `/opt/homebrew/bin/soffice`
   - `/usr/local/bin/soffice`
   - `PATH` resolution via `which soffice`
   - Custom executable path configurable in Settings.
2. **Profile Isolation**: To prevent lockfile collisions with running LibreOffice user sessions or concurrent batch jobs, DocForge runs every headless conversion with an isolated temporary user profile:
   ```bash
   soffice -env:UserInstallation=file:///tmp/docforge_profile_XYZ --headless --invisible --convert-to pdf input.docx
   ```
3. **Security & Timeout Protection**: Commands are invoked directly via `Foundation.Process` (not through shell interpretation), preventing shell injection attacks. An asynchronous watchdog watchdog terminates processes if they exceed timeout limits.
4. **Graceful Degradation**: If LibreOffice is not installed, DocForge continues to handle all PDF tools, image conversions, Apple Vision OCR, and WebKit conversions, while displaying installation guidance for Office tools.

### Installing LibreOffice on macOS
```bash
brew install --cask libreoffice
```
Or download from [libreoffice.org](https://www.libreoffice.org).

---

## Automated Verification Suite

DocForge includes an automated verification test runner (`DocForgeTestRunner`) verifying all engines on actual documents:

```bash
swift run DocForgeTestRunner
```

---

## Building and Packaging

### Running in Development
```bash
# Build and run directly via Swift PM:
swift run DocForge
```

### Packaging `.app` and DMG Installer
Run the included packaging script:
```bash
./package_app.sh
```

This performs:
1. Production release compilation with Whole Module Optimization (`swift build -c release`).
2. Assembly of `DocForge.app` with `Info.plist`, `PkgInfo`, and high-resolution `AppIcon.icns`.
3. Ad-hoc codesigning with hardened runtime capability.
4. Creation of `DocForge-1.0.0.dmg` with an Applications symlink for drag-and-drop installation.

### Opening in Xcode
An Xcode project is included (`DocForge.xcodeproj`), generated via `xcodegen`:
```bash
open DocForge.xcodeproj
```

---

## System Requirements

- **macOS**: macOS 13.0 (Ventura) or later.
- **Architecture**: Apple Silicon (`arm64`) and Intel (`x86_64`).
- **Dependencies**: No external frameworks required for PDF, Image, Web, or OCR operations. LibreOffice is optionally used for Microsoft Office conversions.

---

## License

DocForge is open-source software released under the MIT License.
LibreOffice is licensed under the Mozilla Public License v2.0 (MPL-2.0).

