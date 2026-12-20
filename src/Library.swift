import AppKit
import AVFoundation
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
    @Published private(set) var player: AVPlayer?
    private(set) var mediaLoadFinished = false
    private(set) var videoEnded = false
    private(set) var videoFailed = false
    private var request: PHImageRequestID?
    private var videoObservers: [NSObjectProtocol] = []
    private var generation = 0

    private var albumCandidates: [(id: String, title: String?)] {
        albums.map { (id: $0.localIdentifier, title: $0.localizedTitle) }
    }

    var magicMirrorAlbumID: String? {
        chooseAlbumID(savedID: "", albums: albumCandidates)
    }

    var startHint: String? {
        guard calendars.contains(where: { selected.contains($0.calendarIdentifier) }) else {
            return "Select at least one calendar."
        }
        guard !album.isEmpty else { return "Choose a Photos album." }
        guard let media = mediaAssets(), media.count > 0 else {
            return "Choose an album containing at least one accessible photo or video."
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
            album = chooseAlbumID(savedID: album, albums: albumCandidates) ?? ""
            status = albums.isEmpty ? "Create a regular album in Photos, then reconnect." : ""
        } catch {
            status = error.localizedDescription
        }
    }

    func mediaAssets() -> PHFetchResult<PHAsset>? {
        guard let source = albums.first(where: { $0.localIdentifier == album }) else { return nil }
        let options = PHFetchOptions()
        options.predicate = NSPredicate(
            format: "mediaType == %d OR mediaType == %d",
            PHAssetMediaType.image.rawValue, PHAssetMediaType.video.rawValue
        )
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
        for observer in videoObservers { NotificationCenter.default.removeObserver(observer) }
        videoObservers.removeAll()
        player?.pause()
        player?.replaceCurrentItem(with: nil)
        player = nil
        image = nil
        mediaLoadFinished = false
        videoEnded = false
        videoFailed = false
    }

    func isCurrentMedia(_ token: Int) -> Bool {
        generation == token
    }

    func clearMedia(_ token: Int) {
        if isCurrentMedia(token) { clear() }
    }

    @discardableResult
    func load(_ asset: PHAsset, muted: Bool) -> Int {
        clear()
        let token = generation
        if asset.mediaType == .video {
            let options = PHVideoRequestOptions()
            options.isNetworkAccessAllowed = true
            options.deliveryMode = .automatic
            request = PHImageManager.default().requestAVAsset(forVideo: asset, options: options) {
                [weak self] result, _, _ in
                DispatchQueue.main.async {
                    guard let self, self.isCurrentMedia(token) else { return }
                    self.request = nil
                    if let result { self.prepareVideo(result, token: token, muted: muted) }
                    self.mediaLoadFinished = true
                }
            }
        } else {
            let options = PHImageRequestOptions()
            options.isNetworkAccessAllowed = true
            options.deliveryMode = .highQualityFormat
            request = PHImageManager.default().requestImage(
                for: asset, targetSize: CGSize(width: 3840, height: 2160),
                contentMode: .aspectFit, options: options
            ) { [weak self] result, info in
                let degraded = (info?[PHImageResultIsDegradedKey] as? Bool) == true
                guard !degraded else { return }
                DispatchQueue.main.async {
                    guard let self, self.isCurrentMedia(token) else { return }
                    self.request = nil
                    self.image = result
                    self.mediaLoadFinished = true
                }
            }
        }
        return token
    }

    private func prepareVideo(_ asset: AVAsset, token: Int, muted: Bool) {
        let item = AVPlayerItem(asset: asset)
        let video = AVPlayer(playerItem: item)
        video.isMuted = muted
        video.actionAtItemEnd = .pause
        for name in [AVPlayerItem.didPlayToEndTimeNotification, AVPlayerItem.failedToPlayToEndTimeNotification] {
            let observer = NotificationCenter.default.addObserver(
                forName: name, object: item, queue: .main
            ) { [weak self] _ in
                DispatchQueue.main.async {
                    guard let self, self.isCurrentMedia(token) else { return }
                    if name == AVPlayerItem.failedToPlayToEndTimeNotification {
                        self.videoFailed = true
                    } else {
                        self.videoEnded = true
                    }
                }
            }
            videoObservers.append(observer)
        }
        player = video
    }
}
