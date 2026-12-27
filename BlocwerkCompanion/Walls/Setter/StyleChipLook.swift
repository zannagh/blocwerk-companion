/// How a style or hold-type chip stands: off, on, suggested by the holds, the reader's own vote, or a gym's word.
enum StyleChipLook: Sendable {
    case off, on, inferred, mine, filled
}
