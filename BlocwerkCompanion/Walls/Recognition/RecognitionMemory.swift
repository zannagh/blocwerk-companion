/// What one place's reading has got to, so that a reading after a pause goes on from there.
actor RecognitionMemory {
    private(set) var reader = RecognitionReader()

    func keep(_ next: RecognitionReader) {
        reader = next
    }
}
