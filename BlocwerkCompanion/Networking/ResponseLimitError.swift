/// Why a capped download was broken off.
enum ResponseLimitError: Error, Equatable {
    case tooLarge
    case tooSlow
}
