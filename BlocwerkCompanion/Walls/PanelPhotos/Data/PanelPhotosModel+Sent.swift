import Foundation

/// What became of the photos sent last.
extension PanelPhotosModel {
    /// Asks the instance about the sent update until it waits for its review. Once it failed or is gone, the photos no
    /// longer count as sent; after a failure the page says why.
    func followSent(_ service: any PanelUpdateService, every delay: Duration = .seconds(5)) async {
        while let sentAt = draft.sentAt, let runId = draft.runId, access == .mine, !isSending {
            let end: SentEnd?
            do {
                let run = try await service.run(wallId, runId: runId)
                guard run.id == runId, !run.isWaiting else {
                    return
                }
                end = run.status == PanelUpdateRun.failed ? .failed(run.error) : run.status == PanelUpdateRun.discarded ? .gone : nil
            } catch PanelUpdateError.otherUpdate {
                // Discarded, or a newer one took its place.
                end = .gone
            } catch PanelUpdateError.offline {
                end = nil
            } catch {
                return
            }
            if let end {
                // Sent again, changed or signed out while the instance was asked.
                if draft.sentAt == sentAt, draft.runId == runId, !isSending {
                    markUnsent(end)
                }
                return
            }
            guard (try? await Task.sleep(for: delay)) != nil else {
                return
            }
        }
    }

    private func markUnsent(_ end: SentEnd) {
        var changed = draft
        changed.sentAt = nil
        guard (try? keep(changed)) != nil else {
            return
        }
        if case .failed(let error) = end {
            updateFailure = "\(UpdateRunCopy.failedTitle). \(UpdateRunCopy.failedText(error)) Your photos are still here: change them or send them again."
        }
    }

    private enum SentEnd {
        case failed(String?)
        case gone
    }
}
