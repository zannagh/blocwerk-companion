extension VisitorGymSection {
    /// As the section's page lists it.
    var listed: SectionBoulders {
        SectionBoulders(id: id, name: name, isClosed: false, hasArchive: false, boulders: boulders.map(\.sectionBoulder),
            nextReset: nextReset)
    }

    /// As the map draws its dots.
    var standing: [GymMapBoulder] {
        boulders.map { $0.mapBoulder(in: id) }
    }
}
