import Foundation
import Observation

/// Changes one boulder of a section.
@MainActor
@Observable
final class SectionBoulderEditModel {
    /// Nil until the boulder was read.
    var form: SectionBoulderForm?
    /// The grade can be changed: by the people who run the gym.
    private(set) var gradeIsOpen = false
    /// The boulder is not there, or is not the reader's to change.
    private(set) var isMissing = false
    private(set) var loadError: String?
    private(set) var isBusy = false
    private(set) var error: String?

    private let gymId: UUID
    private let boulderId: UUID
    private let usesFont: Bool
    private let service: any GymService

    init(gymId: UUID, boulderId: UUID, usesFont: Bool, service: any GymService) {
        self.gymId = gymId
        self.boulderId = boulderId
        self.usesFont = usesFont
        self.service = service
    }

    /// Reads the boulder once: what is typed stays when the page appears again.
    func load() async {
        guard form == nil else {
            return
        }
        do {
            let found = try await service.boulder(boulderId, in: gymId)
            guard !Task.isCancelled, form == nil else {
                return
            }
            guard let found, found.mayEdit == true else {
                (isMissing, loadError) = (true, nil)
                return
            }
            (isMissing, loadError, gradeIsOpen) = (false, nil, found.mayGrade == true)
            SectionTagSupport.note([found.tags], from: service.cacheIdentity)
            var opened = SectionBoulderForm(of: found, usesFont: usesFont)
            if gradeIsOpen, SectionTagSupport.isKnown(service.cacheIdentity) {
                opened.tagger = .gym
            }
            form = opened
        } catch {
            if !Task.isCancelled {
                loadError = ActivityError.message(for: error, doing: "load the boulder")
            }
        }
    }

    /// True once it is saved.
    func save() async -> Bool {
        guard !isBusy, let form else {
            return false
        }
        guard let boulder = form.input() else {
            error = "Please pick the colour of the holds."
            return false
        }
        (isBusy, error) = (true, nil)
        defer { isBusy = false }
        do {
            try await service.change(boulderId, in: gymId, to: boulder)
            return true
        } catch {
            self.error = SectionChangeError.message(for: error, failed: "The boulder was not saved")
            if case APIError.rejected = error, let found = try? await service.boulder(boulderId, in: gymId) {
                self.form?.offer(found.levels)
            }
            return false
        }
    }
}
