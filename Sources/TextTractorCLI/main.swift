import Foundation
import ArgumentParser
import TextTractorCore

@main
struct TextTractor: AsyncParsableCommand {
    
    static var configuration = CommandConfiguration(
        abstract: "A utility to extract text from Images and PDFs using Apple Vision."
    )
    
    @Argument(help: "The path to the input image or PDF file.")
    var inputPath: String
    
    @Option(name: .shortAndLong, help: "The path to save the text file. If omitted, prints to stdout.")
    var outputPath: String?
    
    mutating func run() async throws {
        let inputURL = URL(fileURLWithPath: inputPath)
        let service = OCRService()
        
        print("🚜 Starting tractor on: \(inputURL.lastPathComponent)...")
        
        do {
            let extractedText = try await service.processFile(at: inputURL)
            
            if let outputPath = outputPath {
                let outputURL = URL(fileURLWithPath: outputPath)
                try extractedText.write(to: outputURL, atomically: true, encoding: .utf8)
                print("✅ Success! Text saved to: \(outputPath)")
            } else {
                print("\n--- Extracted Text ---\n")
                print(extractedText)
                print("\n----------------------\n")
            }
            
        } catch {
            print("❌ Error: \(error)")
        }
    }
}
