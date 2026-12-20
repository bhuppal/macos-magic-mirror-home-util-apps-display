import AppKit
import EventKit
import Photos

@MainActor
final class Library: ObservableObject {
    private let store = EKEventStore()
    @Published var calendars: [EKCalendar] = []
    @Published var albums: [PHAssetCollection] = []
    @Published var selected = Set(UserDefaults.standard.stringArray(forKey: "calendars") ?? [])
    @Published var album = UserDefaults.standard.string(forKey: "album") ?? ""
    @Published var status = ""
    @Published var image: NSImage?
    private var request: PHImageRequestID?
    private var generation = 0

    var startHint: String? {
        guard calendars.contains(where: { selected.contains($0.calendarIdentifier) }) else {
            return "Select at least one calendar."
        }
        guard !album.isEmpty else { return "Choose a Photos album." }
        guard let images = photos(), images.count > 0 else {
            return "Choose an album containing at least one accessible photo."
        }
        return nil
    }

    func connect() async {
        albums = []
        calendars = []
        do {
            guard try await store.requestFullAccessToEvents() else {
                status = "Allow Full Access to Calendars in System Settings → Privacy & Security."
                return
            }
            calendars = store.calendars(for: .event)
            selected.formIntersection(calendars.map(\.calendarIdentifier))
            let permission = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
            guard permission == .authorized || permission == .limited else {
                status = "Allow Photos access in System Settings → Privacy & Security."
                return
            }
            var results: [PHAssetCollection] = []
            PHAssetCollection.fetchAssetCollections(
                with: .album, subtype: .albumRegular, options: nil
            )
            .enumerateObjects { item, _, _ in results.append(item) }
            albums = results.sorted { ($0.localizedTitle ?? "") < ($1.localizedTitle ?? "") }
            if !albums.contains(where: { $0.localIdentifier == album }) { album = "" }
            status = albums.isEmpty ? "Create a regular album in Photos, then reconnect." : ""
        } catch {
            status = error.localizedDescription
        }
    }

    func photos() -> PHFetchResult<PHAsset>? {
        guard let source = albums.first(where: { $0.localIdentifier == album }) else { return nil }
        let options = PHFetchOptions()
        options.predicate = NSPredicate(format: "mediaType == %d", PHAssetMediaType.image.rawValue)
        return PHAsset.fetchAssets(in: source, options: options)
    }

    func events(at date: Date) -> [EKEvent] {
        let sources = calendars.filter { selected.contains($0.calendarIdentifier) }
        guard !sources.isEmpty else { return [] }
        let grid = monthDays(date)
        let query = store.predicateForEvents(
            withStart: grid.first!.start, end: grid.last!.end, calendars: sources)
        return store.events(matching: query).sorted { $0.startDate < $1.startDate }
    }

    func clear() {
        generation += 1
        if let request { PHImageManager.default().cancelImageRequest(request) }
        request = nil
        image = nil
    }

    func load(_ asset: PHAsset) {
        clear()
        let token = generation
        let options = PHImageRequestOptions()
        options.isNetworkAccessAllowed = true
        request = PHImageManager.default().requestImage(
            for: asset, targetSize: CGSize(width: 3840, height: 2160),
            contentMode: .aspectFit, options: options
        ) { result, _ in
            DispatchQueue.main.async {
                if token == self.generation { self.image = result }
            }
        }
    }
}
