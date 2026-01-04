import Foundation
import Vision
import PDFKit
import AppKit

public enum OCRError: Error {
    case invalidFile
    case pdfConversionFailed
    case processingFailed(Error)
}

public struct OCRService {
    
    public init() {}
    
    /// Processes an image or PDF file and returns any recognized text.
    public func processFile(at url: URL) async throws -> String {
        let resourceValues = try url.resourceValues(forKeys: [.contentTypeKey])
        let type = resourceValues.contentType
        
        if let type = type, type.conforms(to: .pdf) {
            return try await processPDF(url: url)
        } else {
            return try await processImage(url: url)
        }
    }
    
    // MARK: - Image Handling
    private func processImage(url: URL) async throws -> String {
        let requestHandler = VNImageRequestHandler(url: url, options: [:])
        return try await performVisionRequest(on: requestHandler)
    }
    
    private func processImage(cgImage: CGImage) async throws -> String {
        let requestHandler = VNImageRequestHandler(cgImage: cgImage, options: [:])
        return try await performVisionRequest(on: requestHandler)
    }
    
    // MARK: - PDF Handling
    private func processPDF(url: URL) async throws -> String {
        guard let document = PDFDocument(url: url) else {
            throw OCRError.invalidFile
        }
        
        var fullText = ""
        
        for i in 0..<document.pageCount {
            guard let page = document.page(at: i) else { continue }
            
            let pageRect = page.bounds(for: .mediaBox)
            
            // CORRECTED: Use NSImage with a drawing handler (Modern AppKit)
            let image = NSImage(size: pageRect.size, flipped: false) { rect in
                guard let context = NSGraphicsContext.current?.cgContext else { return false }
                
                // Optional: Fill background white to prevent transparency issues with OCR
                context.setFillColor(gray: 1.0, alpha: 1.0)
                context.fill(rect)
                
                page.draw(with: .mediaBox, to: context)
                return true
            }
            
            if let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) {
                let pageText = try await processImage(cgImage: cgImage)
                fullText += "\n--- Page \(i + 1) ---\n"
                fullText += pageText
            }
        }
        
        return fullText
    }    
    // MARK: - Vision Logic
    private func performVisionRequest(on handler: VNImageRequestHandler) async throws -> String {
        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { (request, error) in
                if let error = error {
                    continuation.resume(throwing: OCRError.processingFailed(error))
                    return
                }
                
                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: "")
                    return
                }
                
                let recognizedStrings = observations.compactMap { observation in
                    return observation.topCandidates(1).first?.string
                }
                
                continuation.resume(returning: recognizedStrings.joined(separator: "\n"))
            }
            
            // might as well ask for the best quality
            request.recognitionLevel = .accurate
            request.usesLanguageCorrection = true
            
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: OCRError.processingFailed(error))
            }
        }
    }
}
