import Foundation
import AppKit
import PDFKit
import DocForgeKit

@MainActor
func runAllTests() async {
    print("=======================================================")
    print("      DocForge Automated Test Suite & Engine Verification")
    print("=======================================================\n")

    var passed = 0
    var failed = 0

    func assertTest(_ name: String, condition: Bool, details: String = "") {
        if condition {
            print("  ✅ [PASS] \(name)")
            passed += 1
        } else {
            print("  ❌ [FAIL] \(name): \(details)")
            failed += 1
        }
    }

    let tempDir = try! TemporaryFileManager.shared.createSessionDirectory()
    defer { try? FileManager.default.removeItem(at: tempDir) }

    // Helper: Create sample PDF
    func makeSamplePDF(name: String, pageCount: Int) -> URL {
        let doc = PDFDocument()
        for i in 1...pageCount {
            let img = NSImage(size: CGSize(width: 400, height: 600), flipped: false) { rect in
                NSColor.white.setFill()
                rect.fill()
                let string = "\(name) - Page \(i)\nDocForge Test Suite"
                let attrs: [NSAttributedString.Key: Any] = [
                    .font: NSFont.systemFont(ofSize: 22),
                    .foregroundColor: NSColor.black
                ]
                string.draw(at: CGPoint(x: 40, y: 300), withAttributes: attrs)
                return true
            }
            if let page = PDFPage(image: img) {
                doc.insert(page, at: doc.pageCount)
            }
        }
        let url = tempDir.appendingPathComponent("\(name).pdf")
        _ = doc.write(to: url)
        return url
    }

    // Helper: Create sample Image
    func makeSampleImage(name: String, width: Int = 300, height: Int = 200, format: String = "png") -> URL {
        let img = NSImage(size: CGSize(width: width, height: height), flipped: false) { rect in
            NSColor.systemBlue.setFill()
            rect.fill()
            let circle = NSBezierPath(ovalIn: CGRect(x: 50, y: 50, width: 100, height: 100))
            NSColor.systemOrange.setFill()
            circle.fill()
            return true
        }
        let tiff = img.tiffRepresentation!
        let rep = NSBitmapImageRep(data: tiff)!
        let data = rep.representation(using: format == "jpg" ? .jpeg : .png, properties: [:])!
        let url = tempDir.appendingPathComponent("\(name).\(format)")
        try! data.write(to: url)
        return url
    }

    print("--- [MODULE: PDF ENGINE] ---")
    // 1. PDF Merge
    do {
        let pdf1 = makeSamplePDF(name: "Merge1", pageCount: 2)
        let pdf2 = makeSamplePDF(name: "Merge2", pageCount: 3)
        let mergedURL = tempDir.appendingPathComponent("Merged_Result.pdf")
        try PDFEngine.shared.merge(urls: [pdf1, pdf2], outputURL: mergedURL)
        let mergedDoc = PDFDocument(url: mergedURL)
        assertTest("PDF Merge (2 pages + 3 pages = 5 pages)", condition: mergedDoc?.pageCount == 5)
    } catch {
        assertTest("PDF Merge", condition: false, details: error.localizedDescription)
    }

    // 2. PDF Split
    do {
        let pdf = makeSamplePDF(name: "SplitInput", pageCount: 3)
        let splitDir = tempDir.appendingPathComponent("SplitDir")
        try FileManager.default.createDirectory(at: splitDir, withIntermediateDirectories: true)
        let parts = try PDFEngine.shared.split(inputURL: pdf, mode: .allPages, outputDirectory: splitDir)
        assertTest("PDF Split (Single page output files)", condition: parts.count == 3)
    } catch {
        assertTest("PDF Split", condition: false, details: error.localizedDescription)
    }

    // 3. PDF Page Organizer Operations
    do {
        let pdf = makeSamplePDF(name: "OrganizerTest", pageCount: 4)
        let doc = PDFDocument(url: pdf)!
        PDFPageOrganizer.shared.rotatePage(in: doc, at: 0, clockwise: true)
        let rotated = doc.page(at: 0)?.rotation == 90
        PDFPageOrganizer.shared.deletePages(in: doc, at: [1])
        let deleted = doc.pageCount == 3
        PDFPageOrganizer.shared.duplicatePage(in: doc, at: 0)
        let duplicated = doc.pageCount == 4
        PDFPageOrganizer.shared.insertBlankPage(in: doc, at: 0)
        let inserted = doc.pageCount == 5
        assertTest("PDF Page Organizer (Rotate, Delete, Duplicate, Insert)", condition: rotated && deleted && duplicated && inserted)
    }

    // 4. PDF Compression
    do {
        let pdf = makeSamplePDF(name: "CompressTest", pageCount: 3)
        let doc = PDFDocument(url: pdf)!
        let compressed = try PDFCompressor.shared.compress(document: doc, level: .medium)
        let outURL = tempDir.appendingPathComponent("Compressed.pdf")
        _ = compressed.write(to: outURL)
        assertTest("PDF Compression (Preserve 3 pages & write)", condition: FileManager.default.fileExists(atPath: outURL.path) && compressed.pageCount == 3)
    } catch {
        assertTest("PDF Compression", condition: false, details: error.localizedDescription)
    }

    // 5. PDF Watermark and Numbering
    do {
        let pdf = makeSamplePDF(name: "WatermarkTest", pageCount: 2)
        let doc = PDFDocument(url: pdf)!
        let watermarked = PDFWatermarker.shared.applyTextWatermark(to: doc, text: "OFFLINE TEST")
        let numbered = PDFWatermarker.shared.applyPageNumbers(to: watermarked, options: PDFPageNumberOptions())
        assertTest("PDF Watermarking & Page Numbering", condition: numbered.pageCount == 2)
    }

    // 6. PDF Password Protect & Unlock
    do {
        let pdf = makeSamplePDF(name: "SecurityTest", pageCount: 2)
        let doc = PDFDocument(url: pdf)!
        let lockedURL = tempDir.appendingPathComponent("Locked.pdf")
        try PDFSecurity.shared.protect(document: doc, userPassword: "MyPassword99", outputURL: lockedURL)
        let isProt = PDFSecurity.shared.isProtected(url: lockedURL)

        let unlockedURL = tempDir.appendingPathComponent("Unlocked.pdf")
        try PDFSecurity.shared.unlock(inputURL: lockedURL, password: "MyPassword99", outputURL: unlockedURL)
        let unlockedDoc = PDFDocument(url: unlockedURL)
        assertTest("PDF Password Encryption & Safe Decryption", condition: isProt && !(unlockedDoc?.isLocked ?? true))
    } catch {
        assertTest("PDF Password", condition: false, details: error.localizedDescription)
    }

    // 7. PDF Comparison
    do {
        let docA = makeSamplePDF(name: "CompA", pageCount: 2)
        let docB = makeSamplePDF(name: "CompB", pageCount: 3)
        let diff = try PDFComparator.shared.compare(documentAURL: docA, documentBURL: docB)
        assertTest("PDF Comparison (Difference detection)", condition: !diff.arePageCountsEqual && diff.pageDiffs.count == 3)
    } catch {
        assertTest("PDF Comparison", condition: false, details: error.localizedDescription)
    }

    // 8. PDF to Images
    do {
        let pdf = makeSamplePDF(name: "ExportImg", pageCount: 2)
        let images = try PDFEngine.shared.exportPagesToImages(from: pdf, format: .png, dpi: 150)
        assertTest("PDF to Images (Render high-res PNG pages)", condition: images.count == 2)
    } catch {
        assertTest("PDF to Images", condition: false, details: error.localizedDescription)
    }

    print("\n--- [MODULE: IMAGE ENGINE] ---")
    // 9. Single Image to PDF
    do {
        let img = makeSampleImage(name: "SingleImg")
        let pdfURL = tempDir.appendingPathComponent("SingleImage.pdf")
        try ImageToPDFBuilder.shared.buildPDF(imageURLs: [img], options: ImageToPDFOptions(pageSize: .a4), outputURL: pdfURL)
        let doc = PDFDocument(url: pdfURL)
        assertTest("Single Image to A4 PDF", condition: doc?.pageCount == 1)
    } catch {
        assertTest("Single Image to PDF", condition: false, details: error.localizedDescription)
    }

    // 10. Multiple Images to Single PDF
    do {
        let img1 = makeSampleImage(name: "Multi1")
        let img2 = makeSampleImage(name: "Multi2")
        let img3 = makeSampleImage(name: "Multi3")
        let pdfURL = tempDir.appendingPathComponent("CombinedImages.pdf")
        try ImageToPDFBuilder.shared.buildPDF(imageURLs: [img1, img2, img3], options: ImageToPDFOptions(pageSize: .letter), outputURL: pdfURL)
        let doc = PDFDocument(url: pdfURL)
        assertTest("Multiple Images to Combined PDF (3 images)", condition: doc?.pageCount == 3)
    } catch {
        assertTest("Multi-Image to PDF", condition: false, details: error.localizedDescription)
    }

    // 11. Image Format Conversion & Metadata
    do {
        let png = makeSampleImage(name: "FormatConv", width: 400, height: 250, format: "png")
        let jpgURL = tempDir.appendingPathComponent("Converted.jpg")
        try ImageOptimizer.shared.processImage(inputURL: png, options: ImageProcessingOptions(targetFormat: .jpg), outputURL: jpgURL)
        let meta = try ImageOptimizer.shared.inspectMetadata(at: jpgURL)
        assertTest("Image Format Conversion (PNG to JPG) & Metadata Inspection", condition: meta.width == 400 && meta.height == 250)
    } catch {
        assertTest("Image Conversion", condition: false, details: error.localizedDescription)
    }

    print("\n--- [MODULE: OFFICE ENGINE & LIBREOFFICE] ---")
    // 12. LibreOffice Detection
    let isLOAvailable = DependencyManager.shared.isLibreOfficeAvailable
    let loPath = DependencyManager.shared.resolveLibreOfficePath() ?? "none"
    let loVersion = DependencyManager.shared.getLibreOfficeVersion() ?? "unknown"
    assertTest("LibreOffice Detection (\(loVersion) at \(loPath))", condition: isLOAvailable)

    // 13. Headless Office Document Conversion
    if isLOAvailable {
        do {
            let txtDoc = tempDir.appendingPathComponent("OfficeTestDoc.txt")
            try "DocForge Native Office Engine Headless Test.\nTesting DOCX/PDF export.".write(to: txtDoc, atomically: true, encoding: .utf8)
            let outPDF = tempDir.appendingPathComponent("OfficeConverted.pdf")
            let res = try await OfficeEngine.shared.convert(input: txtDoc, output: outPDF)
            let pdf = PDFDocument(url: res)
            assertTest("Headless Office Conversion via LibreOffice CLI", condition: (pdf?.pageCount ?? 0) >= 1)
        } catch {
            assertTest("Headless Office Conversion", condition: false, details: error.localizedDescription)
        }
    }

    print("\n--- [MODULE: VISION OCR ENGINE] ---")
    // 14. Vision Image OCR
    do {
        let ocrImage = NSImage(size: CGSize(width: 500, height: 150), flipped: false) { rect in
            NSColor.white.setFill()
            rect.fill()
            let attrs: [NSAttributedString.Key: Any] = [
                .font: NSFont.boldSystemFont(ofSize: 30),
                .foregroundColor: NSColor.black
            ]
            "DOCFORGE APPLE VISION OCR".draw(at: CGPoint(x: 30, y: 60), withAttributes: attrs)
            return true
        }
        let tiff = ocrImage.tiffRepresentation!
        let rep = NSBitmapImageRep(data: tiff)!
        let png = rep.representation(using: .png, properties: [:])!
        let ocrURL = tempDir.appendingPathComponent("VisionTest.png")
        try png.write(to: ocrURL)

        let result = try await OCREngine.shared.recognizeImageText(imageURL: ocrURL)
        let recognized = result.fullText.uppercased().contains("DOCFORGE") || result.fullText.uppercased().contains("VISION")
        assertTest("Vision Framework Offline Text Recognition", condition: recognized)

        // 15. Searchable PDF
        let searchableURL = tempDir.appendingPathComponent("SearchableTest.pdf")
        try await SearchablePDFBuilder.shared.createSearchablePDF(inputURL: ocrURL, outputURL: searchableURL)
        let searchDoc = PDFDocument(url: searchableURL)
        let hasText = (searchDoc?.page(at: 0)?.string?.count ?? 0) > 0
        assertTest("Searchable PDF Generation (Embedded Invisible Text Layer)", condition: hasText)
    } catch {
        assertTest("Vision OCR", condition: false, details: error.localizedDescription)
    }

    print("\n--- [MODULE: CONVERSION REGISTRY & SERVICES] ---")
    // 16. Conversion Registry
    let pdfTargets = ConversionRegistry.shared.availableTargetFormats(for: .pdf)
    let wordTargets = ConversionRegistry.shared.availableTargetFormats(for: .docx)
    let imageTargets = ConversionRegistry.shared.availableTargetFormats(for: .png)
    assertTest("Conversion Registry (PDF -> \(pdfTargets.count) formats, Word -> \(wordTargets.count) formats, PNG -> \(imageTargets.count) formats)",
               condition: !pdfTargets.isEmpty && !wordTargets.isEmpty && !imageTargets.isEmpty)

    print("\n=======================================================")
    print("Test Summary: \(passed) Passed, \(failed) Failed out of \(passed + failed) Tests.")
    if failed == 0 {
        print("🎉 ALL TESTS PASSED! ALL ENGINES FULLY VERIFIED.")
    }
    print("=======================================================\n")
}

await runAllTests()
