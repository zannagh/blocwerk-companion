import Foundation

/// Writes a multipart/form-data body to a file, streaming file parts in 1 MiB chunks, so a clip of a gigabyte never
/// sits in memory. A background upload task sends the file and takes its `Content-Length` from it.
enum MultipartBody {
    static func newBoundary() -> String {
        "bwk-\(UUID().uuidString.lowercased())"
    }

    /// Writes `parts` to `destination` and returns the body's size in bytes.
    @discardableResult
    static func write(_ parts: [MultipartPart], boundary: String, to destination: URL) throws -> Int64 {
        FileManager.default.createFile(
            atPath: destination.path(percentEncoded: false), contents: nil, attributes: [.protectionKey: UploadFiles.protection])
        let output = try FileHandle(forWritingTo: destination)
        defer { try? output.close() }
        var total: Int64 = 0
        func put(_ data: Data) throws {
            try output.write(contentsOf: data)
            total += Int64(data.count)
        }
        for part in parts {
            try put(Data("--\(boundary)\r\n".utf8))
            switch part {
            case .data(let name, let fileName, let contentType, let bytes):
                try put(Data(header(name: name, fileName: fileName, contentType: contentType).utf8))
                try put(bytes)
            case .file(let name, let fileName, let contentType, let source):
                try put(Data(header(name: name, fileName: fileName, contentType: contentType).utf8))
                let input = try FileHandle(forReadingFrom: source)
                defer { try? input.close() }
                while let chunk = try input.read(upToCount: 1 << 20), !chunk.isEmpty {
                    try put(chunk)
                }
            }
            try put(Data("\r\n".utf8))
        }
        try put(Data("--\(boundary)--\r\n".utf8))
        return total
    }

    private static func header(name: String, fileName: String?, contentType: String?) -> String {
        var text = "Content-Disposition: form-data; name=\"\(escape(name))\""
        if let fileName {
            text += "; filename=\"\(escape(fileName))\""
        }
        text += "\r\n"
        if let contentType {
            text += "Content-Type: \(contentType)\r\n"
        }
        return text + "\r\n"
    }

    /// A quote or a line break in a name would end the header early.
    private static func escape(_ value: String) -> String {
        value.replacingOccurrences(of: "\"", with: "%22").replacingOccurrences(of: "\r", with: "").replacingOccurrences(of: "\n", with: "")
    }
}
