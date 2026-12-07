/// Why bytes are not one whole `BWM1` mesh piece.
enum ScanMeshReadError: Error {
    case notAPiece, cutOff, badIndex
}
