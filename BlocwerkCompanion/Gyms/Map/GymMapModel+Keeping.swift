import Foundation

/// Keeping the filter: saved once the picking rests, or at once when the page is left.
extension GymMapModel {
    /// Waits for the filter to be kept.
    func finishSaving() async {
        await saving?.value
    }

    /// Leaving the page: what waits to be kept is kept now, not after the picking rests.
    func flushFilter() async {
        guard let memory = unsaved else {
            return
        }
        unsaved = nil
        saving?.cancel()
        await saving?.value
        await keeper.keep(memory)
    }

    /// The value to keep is taken now: the model may be gone when the picking has rested.
    func remember() {
        guard !isVisitor else {
            return
        }
        let earlier = saving
        let (kept, delay) = (keeper, saveDelay)
        let memory = filter.memory
        unsaved = memory
        earlier?.cancel()
        saving = Task { [weak self] in
            await earlier?.value
            guard (try? await Task.sleep(for: delay)) != nil, self?.unsaved != nil else {
                return
            }
            self?.unsaved = nil
            await kept.keep(memory)
        }
    }
}
