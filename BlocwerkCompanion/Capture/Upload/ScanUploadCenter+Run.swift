import Foundation

extension ScanUploadCenter {
    func launch(_ record: ScanUploadRecord, client: APIClient) {
        let scanId = record.scanId
        let token = UUID()
        let task = Task { [weak self, sweep = sweeping] in
            await sweep?.value
            // Time to start the next chunk's task as the app goes to the background; the system sends it from there.
            let activity = BackgroundActivity(name: "scan-upload") {}
            await self?.drive(record, client: client)
            activity.end()
            if self?.runs[scanId]?.token == token {
                self?.runs[scanId] = nil
            }
            if self?.record(scanId) == nil { // taken off the list while its last chunk was cut out
                ScanChunkFiles.removeAll(scanId: scanId)
            }
        }
        runs[scanId] = (token, task)
    }

    /// Waits for a network the upload may use, runs it, and settles the record with how it ended. Losing the connection
    /// is not an end: it waits and runs again.
    private func drive(_ record: ScanUploadRecord, client: APIClient) async {
        let scanId = record.scanId
        var api = ScanUploadAPI(client: client, wallId: record.wallId)
        api.allowsCellular = record.allowsCellular
        let uploader = makeUploader(api, record.allowsCellular)
        needsUpdate.remove(scanId)
        while !Task.isCancelled {
            guard await waitForNetwork(scanId, allowsCellular: record.allowsCellular) else {
                return
            }
            do {
                let package = try ScanUploadPackage.read(folder(of: record))
                let state = try await uploader.run(package, report: reporter(for: scanId))
                progress[scanId] = ScanUploadProgress(phase: .received, sentBytes: state.totalBytes, totalBytes: state.totalBytes, filesLeft: 0)
                settle(scanId, .received(at: .now))
                ScanChunkFiles.removeAll(scanId: scanId)
                RecoveryBackup.remove(from: folder(of: record))
                return
            } catch is CancellationError {
                return
            } catch let error as ScanUploadError where error.isRetryable {
                // No connection, or a busy instance, for longer than one run tries: wait, then run again.
                try? await Task.sleep(for: offlinePause)
            } catch ScanUploadError.appTooOld {
                // Not stopped: the updated app goes on with it at launch.
                needsUpdate.insert(scanId)
                return
            } catch ScanUploadError.signedOut {
                // The key no longer works: it goes on by itself once this person is signed in again.
                return
            } catch let error as ScanUploadError {
                settle(scanId, .stopped(message: error.message))
                await checkOlderVersion(after: error, api: api, scanId: scanId)
                return
            } catch {
                settle(scanId, .stopped(message: error.localizedDescription))
                return
            }
        }
    }

    /// Returns once the network allows sending; false when the run was cancelled meanwhile.
    private func waitForNetwork(_ scanId: UUID, allowsCellular: Bool) async -> Bool {
        for await current in network.updates() {
            if current.allows(cellular: allowsCellular) {
                waitingForNetwork.remove(scanId)
                return !Task.isCancelled
            }
            waitingForNetwork.insert(scanId)
        }
        return false
    }

    private func reporter(for scanId: UUID) -> @Sendable (ScanUploadProgress) -> Void {
        let latest = LatestProgress()
        return { [weak self] progress in
            latest.set(progress)
            Task { @MainActor [weak self] in
                // An upload taken off the list, or settled as received, keeps no late report.
                guard let self, let current = latest.current, let record = self.record(scanId), !record.status.isReceived else {
                    return
                }
                self.progress[scanId] = current
            }
        }
    }

    /// A 409 at the begin may mean the instance received this scan already with its earlier manifest: then it can
    /// only go again as a new scan, which the sheet offers.
    private func checkOlderVersion(after error: ScanUploadError, api: ScanUploadAPI, scanId: UUID) async {
        guard case .refused(409, _, _) = error, (try? await api.state(scanId: scanId))?.isReceived == true,
              let index = records.firstIndex(where: { $0.scanId == scanId })
        else {
            return
        }
        records[index].serverHasOlderVersion = true
        persist()
    }

    private func settle(_ scanId: UUID, _ status: ScanUploadStatus) {
        guard let index = records.firstIndex(where: { $0.scanId == scanId }) else {
            return
        }
        records[index].status = status
        persist()
    }
}
