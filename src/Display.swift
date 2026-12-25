import AppKit
import AVFoundation
import CoreMedia
import EventKit
import Photos
import QuartzCore
import SwiftUI

@main
struct DisplayApp: App {
    var body: some Scene {
        Window("Magic Mirror", id: "display") {
            Display()
                .frame(minWidth: 760, minHeight: 505)
        }
        .defaultSize(width: 940, height: 650)
    }
}

struct Display: View {
    @StateObject private var library = Library()
    @AppStorage("calendarDurationSeconds") private var calendarSeconds = DisplayTiming.calendarDefault
    @AppStorage("albumDurationSeconds") private var albumSeconds = DisplayTiming.albumDefault
    @AppStorage("cameraDurationSeconds") private var cameraSeconds = DisplayTiming.cameraDefault
    @AppStorage("randomThemes") private var randomThemes = true
    @AppStorage("photoTheme") private var theme = PhotoTheme.space
    @AppStorage("albumVideosMuted") private var albumVideosMuted = true
    @StateObject private var session = Session()
    @StateObject private var power = DisplayPower()
    @AppStorage("dailyDisplayScheduleEnabled") private var dailyScheduleEnabled = true
    @AppStorage("dailyDisplayWakeMinute") private var wakeMinute = DailyDisplaySchedule.defaultWake
    @AppStorage("dailyDisplaySleepMinute") private var sleepMinute = DailyDisplaySchedule.defaultSleep

    private var dailySchedule: DailyDisplaySchedule {
        DailyDisplaySchedule(enabled: dailyScheduleEnabled, wakeMinute: wakeMinute, sleepMinute: sleepMinute)
    }

    private func timeBinding(_ value: Binding<Int>) -> Binding<Date> {
        Binding(get: {
            let minutes = min(1439, max(0, value.wrappedValue))
            return Calendar.current.date(bySettingHour: minutes / 60, minute: minutes % 60,
                                         second: 0, of: Date()) ?? Date()
        }, set: { date in
            value.wrappedValue = Calendar.current.component(.hour, from: date) * 60
                + Calendar.current.component(.minute, from: date)
        })
    }
    @AppStorage("publicCamerasEnabled") private var publicCamerasEnabled = false
    @State private var cameraPreview: PublicCamera?
    @AppStorage("learningSlidesEnabled") private var learningSlidesEnabled = true
    @AppStorage("learningGapMinutes") private var learningGapMinutes = LearningSchedule.defaultGapMinutes
    @State private var learningPreviewIndex = 0
    @State private var showingLearningPreview = false

    var body: some View {
        // A stable outer container keeps the scheduler alive when slide content is removed.
        ZStack {
            if session.running && session.overnight {
                // No media, WebKit, audio, or ongoing slide timer overnight.
                Color.black.ignoresSafeArea()
                    .contentShape(Rectangle())
                    .onTapGesture { stop() }
                    .onExitCommand { stop() }
            } else if session.running {
                ZStack {
                    Color.black.ignoresSafeArea()
                    if let camera = session.camera {
                        PublicCameraView(camera: camera, closeTitle: "Skip Camera") { status in
                            guard session.camera?.id == camera.id else { return }
                            if status == .playing { session.cameraIsPlaying = true }
                            if status == .unavailable { session.camera = nil }
                        } close: {
                            session.camera = nil
                        }
                        .id(camera.id)
                    } else {
                        Group {
                            if let slide = session.learningSlide {
                                LearningSlideView(slide: slide)
                            } else if let player = library.player, session.showingVideo {
                                AlbumVideoSurface(player: player)
                                    .accessibilityLabel("Album video")
                            } else if let image = library.image {
                                PhotoFrame(
                                    image: image,
                                    theme: randomThemes ? session.background ?? .space : theme
                                )
                            } else {
                                TimelineView(.everyMinute) { clock in
                                    MonthView(
                                        today: session.start, events: session.events, page: session.page
                                    )
                                    .environment(
                                        \.colorScheme, usesLightMode(at: clock.date) ? .light : .dark)
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(Rectangle())
                        .onTapGesture { stop() }
                    }
                }
                .onExitCommand { stop() }
                .onDisappear {
                    library.clear()
                    session.showingVideo = false
                    session.learningSlide = nil
                }
                .task { await cycle() }
            } else {
                setup
            }
        }
        .task(id: session.running) {
            guard session.running else { return }
            await monitorDailySchedule()
        }
        .onReceive(
            NotificationCenter.default.publisher(for: NSWindow.didExitFullScreenNotification)
        ) { _ in
            finishSession()
        }
        .onDisappear { finishSession() }
        .sheet(isPresented: $showingPreferences) { settingsSheet }
    }

    @State private var showingPreferences = false

    private var setup: some View {
        let hint = library.startHint
        return VStack(spacing: 0) {
            displayHeader(hint: hint)
            Divider()
            ScrollView {
                HStack(alignment: .top, spacing: 18) {
                    VStack(alignment: .leading, spacing: 14) {
                        previewCard
                        if let warning = power.warning {
                            Label(warning, systemImage: "exclamationmark.triangle")
                                .font(.callout)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        if !library.status.isEmpty {
                            Label(library.status, systemImage: "info.circle")
                                .font(.callout)
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .frame(maxWidth: .infinity)
                    VStack(spacing: 14) {
                        albumCard
                        calendarsCard
                    }
                    .frame(width: 290)
                }
                .frame(maxWidth: 1080)
                .padding(22)
                .frame(maxWidth: .infinity)
            }
            Divider()
            HStack(spacing: 10) {
                Label("Calendar \(calendarSeconds)s · Photos \(albumSeconds)s · Full videos", systemImage: "clock")
                Spacer()
                Text("Esc exits full screen")
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 24)
            .padding(.vertical, 12)
            .accessibilityElement(children: .combine)
        }
        .background(Color(nsColor: .windowBackgroundColor))
    }

    private func displayHeader(hint: String?) -> some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 13)
                    .fill(LinearGradient(colors: [.indigo, .blue], startPoint: .topLeading, endPoint: .bottomTrailing))
                    .frame(width: 48, height: 48)
                Image(systemName: "sparkles").font(.title2.weight(.semibold)).foregroundStyle(.white)
            }
            .accessibilityHidden(true)

            VStack(alignment: .leading, spacing: 4) {
                Text("Magic Mirror")
                    .font(.system(.largeTitle, design: .rounded).bold())
                    .accessibilityAddTraits(.isHeader)
                Text(hint ?? "Your family display is ready.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 14)
            Button {
                showingPreferences = true
            } label: {
                Label("Settings", systemImage: "gearshape")
            }
            .controlSize(.large)

            Button(action: start) {
                Label("Start Full Screen", systemImage: "play.fill")
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .disabled(session.busy || hint != nil)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 18)
    }

    private var previewCard: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Label("Monthly calendar", systemImage: "calendar")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Text("LAYOUT PREVIEW")
                    .font(.caption2.weight(.semibold))
                    .tracking(0.8)
                    .foregroundStyle(.secondary)
            }
            TimelineView(.everyMinute) { clock in
                MonthView(today: clock.date, events: [], page: 0)
                    .environment(\.colorScheme, usesLightMode(at: clock.date) ? .light : .dark)
            }
            .frame(height: 280)
            .clipShape(RoundedRectangle(cornerRadius: 10))
            .overlay {
                RoundedRectangle(cornerRadius: 10).strokeBorder(Color.secondary.opacity(0.2))
                    .allowsHitTesting(false)
            }
            Text("Your events and album media appear only when you start the display.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(16)
        .background(cardSurface)
    }

    private var albumCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Family album", systemImage: "photo.stack")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            if library.albums.isEmpty {
                Text("Connect Apple Photos to use the MagicMirror album or choose another.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                Picker("Apple Photos album", selection: $library.album) {
                    Text("Choose an album").tag("")
                    ForEach(library.albums, id: \.localIdentifier) { album in
                        Text(album.localizedTitle ?? "Untitled").tag(album.localIdentifier)
                    }
                }
                .labelsHidden()
                .help("Choose the album for the slideshow.")
                if let suggested = library.magicMirrorAlbumID, library.album != suggested {
                    Button("Use MagicMirror") { library.album = suggested }
                        .controlSize(.small)
                }
                if library.magicMirrorAlbumID == nil {
                    Text("No MagicMirror album found. Choose an existing album or create one in Photos, then reload.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            Button(session.busy ? "Connecting…" : (library.albums.isEmpty ? "Connect Calendars and Photos" : "Reload Sources")) {
                session.busy = true
                Task {
                    await library.connect()
                    session.busy = false
                }
            }
            .disabled(session.busy)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(cardSurface)
    }

    private var calendarsCard: some View {
        VStack(alignment: .leading, spacing: 11) {
            Label("Calendars", systemImage: "calendar")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            if library.calendars.isEmpty {
                Text("Connect to choose which calendars appear on the display.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(library.calendars, id: \.calendarIdentifier) { item in
                    let id = item.calendarIdentifier
                    Toggle(isOn: Binding(
                        get: { library.selected.contains(id) },
                        set: { enabled in
                            if enabled {
                                library.selected.insert(id)
                            } else {
                                library.selected.remove(id)
                            }
                        }
                    )) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Circle().fill(Color(cgColor: item.cgColor))
                                .frame(width: 7, height: 7)
                                .accessibilityHidden(true)
                            VStack(alignment: .leading, spacing: 2) {
                                Text(item.title)
                                Text(item.source.title).font(.caption2).foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            Text("Magic Mirror reads events. It doesn’t edit them.")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(cardSurface)
    }

    private var cardSurface: some View {
        RoundedRectangle(cornerRadius: 15)
            .fill(Color(nsColor: .controlBackgroundColor))
            .overlay {
                RoundedRectangle(cornerRadius: 15).strokeBorder(Color.secondary.opacity(0.18))
            }
    }

    private var settingsSheet: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text("Display Settings").font(.title2.bold())
                Spacer()
                Button("Done") { showingPreferences = false }
                    .keyboardShortcut(.defaultAction)
            }
            .padding(20)
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    GroupBox("Daily Display Schedule") {
                        VStack(alignment: .leading, spacing: 9) {
                            Toggle("Automatically sleep and wake the display", isOn: $dailyScheduleEnabled)
                            if dailyScheduleEnabled {
                                DatePicker("Wake display", selection: timeBinding($wakeMinute), displayedComponents: .hourAndMinute)
                                DatePicker("Sleep display", selection: timeBinding($sleepMinute), displayedComponents: .hourAndMinute)
                                Button("Use 6 AM–9 PM defaults") {
                                    wakeMinute = DailyDisplaySchedule.defaultWake
                                    sleepMinute = DailyDisplaySchedule.defaultSleep
                                }
                                if wakeMinute == sleepMinute {
                                    Text("Matching times mean the display stays active all day.")
                                        .font(.callout).foregroundStyle(.secondary)
                                }
                            }
                            Text("Only while full screen is running. All connected screens sleep; the Mac stays awake to resume. macOS lock settings still apply. Keep the Mac plugged in and its lid open.")
                                .font(.callout).foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                    }
                    GroupBox("Photos and videos") {
                        VStack(alignment: .leading, spacing: 12) {
                            Stepper("Calendar: \(calendarSeconds) seconds",
                                    value: $calendarSeconds, in: DisplayTiming.slideRange, step: 5)
                            Stepper("Each photo: \(albumSeconds) seconds",
                                    value: $albumSeconds, in: DisplayTiming.slideRange, step: 5)
                            Button("Use 30-second defaults") {
                                calendarSeconds = DisplayTiming.calendarDefault
                                albumSeconds = DisplayTiming.albumDefault
                            }
                            Text("Videos play to the end before the next slide.")
                                .font(.callout)
                                .foregroundStyle(.secondary)
                            Toggle("Mute album videos", isOn: $albumVideosMuted)
                            Toggle("Random theme for each photo", isOn: $randomThemes)
                            if !randomThemes {
                                Picker("Photo background", selection: $theme) {
                                    ForEach(PhotoTheme.allCases, id: \.self) { option in
                                        Text(option.rawValue).tag(option)
                                    }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                    }
                    GroupBox("Kids' Learning") {
                        VStack(alignment: .leading, spacing: 9) {
                            Toggle("Show alphabet and counting slides", isOn: $learningSlidesEnabled)
                            if learningSlidesEnabled {
                                Stepper("Time between learning slides: \(learningGapMinutes) minutes",
                                        value: $learningGapMinutes, in: LearningSchedule.gapRange)
                            }
                            Text("A–Z, then 1–10 through 91–100. Each board stays on screen for 5 minutes. Full videos finish before a learning slide appears.")
                                .font(.callout)
                                .foregroundStyle(.secondary)
                            Picker("Preview learning slide", selection: $learningPreviewIndex) {
                                ForEach(LearningSlide.all.indices, id: \.self) { index in
                                    Text(LearningSlide.all[index].title).tag(index)
                                }
                            }
                            Button("Preview Learning Slide") { showingLearningPreview = true }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                    }
                    GroupBox("World Cameras") {
                        VStack(alignment: .leading, spacing: 9) {
                            Toggle("Show public cameras", isOn: $publicCamerasEnabled)
                            if publicCamerasEnabled {
                                Stepper("Camera break: \(cameraSeconds) seconds",
                                        value: $cameraSeconds, in: DisplayTiming.cameraRange, step: 15)
                            }
                            Text("Camera breaks begin at the next slide change after each 15-minute mark, including after a video finishes. Public video starts muted and may show ads.")
                                .font(.callout)
                                .foregroundStyle(.secondary)
                            if publicCamerasEnabled {
                                ForEach(PublicCamera.all) { camera in
                                    Button("Preview: " + camera.place) { cameraPreview = camera }
                                }
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(8)
                    }
                    Text("Calendar appearance: light from 7:00 AM to 5:00 PM, dark at other times.")
                        .font(.callout)
                        .foregroundStyle(.secondary)
                }
                .padding(20)
            }
        }
        .frame(width: 570, height: 495)
        .sheet(item: $cameraPreview) { camera in
            PublicCameraView(camera: camera, closeTitle: "Done", onStatus: { _ in }) {
                cameraPreview = nil
            }
            .frame(width: 680, height: 450)
        }
        .sheet(isPresented: $showingLearningPreview) {
            VStack(spacing: 0) {
                LearningSlideView(slide: LearningSlide.all[learningPreviewIndex])
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                HStack {
                    Spacer()
                    Button("Done") { showingLearningPreview = false }
                        .keyboardShortcut(.defaultAction)
                }
                .padding(12)
            }
            .frame(width: 820, height: 530)
        }
    }

    private func start() {
        if let reason = library.startHint {
            library.status = reason
            return
        }
        UserDefaults.standard.set(Array(library.selected), forKey: "calendars")
        UserDefaults.standard.set(library.album, forKey: "album")
        library.status = ""
        session.overnight = !dailySchedule.isAwake(at: Date())
        session.running = true
        if let window = NSApp.keyWindow, !window.styleMask.contains(.fullScreen) {
            window.toggleFullScreen(nil)
        }
    }

    private func finishSession() {
        session.running = false
        session.overnight = false
        clearPlayback()
        power.stop()
    }

    private func clearPlayback() {
        session.camera = nil
        session.cameraIsPlaying = false
        session.showingVideo = false
        session.learningSlide = nil
        library.clear()
    }

    private func stop() {
        finishSession()
        if let window = NSApp.keyWindow, window.styleMask.contains(.fullScreen) {
            window.toggleFullScreen(nil)
        }
    }

    @MainActor private func monitorDailySchedule() async {
        // Reevaluate real local time instead of sleeping for a fixed number of hours.
        // This handles DST, timezone changes and returning from manual system sleep.
        // Give the initial fullscreen transition time to settle before blanking.
        if session.overnight {
            do { try await Task.sleep(for: .seconds(1)) } catch { return }
        }
        while !Task.isCancelled && session.running {
            let shouldSleep = !dailySchedule.isAwake(at: Date())
            if shouldSleep != session.overnight {
                session.overnight = shouldSleep
                if shouldSleep { clearPlayback() }
            }
            power.apply(isAwake: !shouldSleep)
            do { try await Task.sleep(for: .seconds(1)) } catch { return }
        }
    }

    @MainActor private func cycle() async {
        session.page = 0
        session.start = Date()
        session.events = library.events(at: session.start)
        var rotation = Rotation()
        // Keep one album snapshot for a fair shuffle even if Photos is edited mid-session.
        let assets = library.mediaAssets()
        var cameras = CameraSchedule()
        var learning = LearningSchedule(gapMinutes: learningGapMinutes)
        let clock = ContinuousClock()
        let startedAt = clock.now
        while !Task.isCancelled && session.running && !session.overnight {
            if publicCamerasEnabled, let next = cameras.take(at: startedAt.duration(to: clock.now), count: PublicCamera.all.count) {
                await showCamera(PublicCamera.all[next])
            }
            guard !Task.isCancelled, session.running, !session.overnight else { return }
            if learningSlidesEnabled, let slide = learning.take(at: startedAt.duration(to: clock.now)) {
                await showLearning(slide)
                guard !Task.isCancelled, session.running, !session.overnight else { return }
                if publicCamerasEnabled, let next = cameras.take(at: startedAt.duration(to: clock.now), count: PublicCamera.all.count) {
                    await showCamera(PublicCamera.all[next])
                }
            }
            guard !Task.isCancelled, session.running, !session.overnight else { return }
            session.start = Date()
            session.events = library.events(at: session.start)
            library.clear()
            let displaySeconds = DisplayTiming.slide(calendarSeconds)
            for tick in 1...displaySeconds {
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                guard !Task.isCancelled, session.running, !session.overnight else { return }
                if !Calendar.current.isDateInToday(session.start) {
                    session.start = Date()
                    session.events = library.events(at: session.start)
                    session.page = 0
                } else if tick % max(1, min(8, displaySeconds / 2)) == 0 && tick < displaySeconds {
                    session.page += 1
                }
            }
            if publicCamerasEnabled, let next = cameras.take(at: startedAt.duration(to: clock.now), count: PublicCamera.all.count) {
                await showCamera(PublicCamera.all[next])
            }
            guard !Task.isCancelled, session.running, !session.overnight else { return }
            if learningSlidesEnabled, let slide = learning.take(at: startedAt.duration(to: clock.now)) {
                await showLearning(slide)
                guard !Task.isCancelled, session.running, !session.overnight else { return }
                if publicCamerasEnabled, let next = cameras.take(at: startedAt.duration(to: clock.now), count: PublicCamera.all.count) {
                    await showCamera(PublicCamera.all[next])
                }
            }
            guard !Task.isCancelled, session.running, !session.overnight else { return }
            rotation.advance(count: assets?.count ?? 0)
            if let index = rotation.photoIndex, let assets {
                let asset = assets.object(at: index)
                if asset.mediaType == .image, randomThemes {
                    session.background = PhotoTheme.allCases.filter {
                        $0 != .plain && $0 != session.background
                    }.randomElement()
                }
                await showMedia(asset, photoSeconds: DisplayTiming.slide(albumSeconds))
                rotation.advance(count: assets.count)
            }
        }
    }

    @MainActor private func showMedia(_ asset: PHAsset, photoSeconds: Int) async {
        let token = library.load(asset, muted: albumVideosMuted)
        defer {
            if library.isCurrentMedia(token) {
                library.clearMedia(token)
                session.showingVideo = false
            }
        }
        let clock = ContinuousClock()
        let loadDeadline = clock.now.advanced(by: .seconds(8))
        while !Task.isCancelled, session.running, !session.overnight, library.isCurrentMedia(token), clock.now < loadDeadline {
            if let player = library.player {
                guard let item = player.currentItem, item.status != .failed, !library.videoFailed else { return }
                if item.status == .readyToPlay {
                    session.showingVideo = true
                    player.play()
                    let playbackStart = clock.now
                    var watchdog = VideoPlaybackWatchdog()
                    // A video is never timed like a photo. Wait for AVPlayer's
                    // end notification; only skip failures or prolonged stalls.
                    while !Task.isCancelled, session.running, !session.overnight, library.isCurrentMedia(token),
                          watchdog.shouldContinue(
                            positionSeconds: CMTimeGetSeconds(player.currentTime()),
                            elapsed: playbackStart.duration(to: clock.now),
                            ended: library.videoEnded,
                            failed: library.videoFailed || item.status == .failed
                          ) {
                        do { try await Task.sleep(for: .milliseconds(100)) }
                        catch { return }
                    }
                    return
                }
            } else if library.mediaLoadFinished {
                guard library.image != nil else { return }
                try? await Task.sleep(for: .seconds(photoSeconds))
                return
            }
            do { try await clock.sleep(until: min(loadDeadline, clock.now.advanced(by: .milliseconds(100)))) }
            catch { return }
        }
    }

    @MainActor private func showLearning(_ slide: LearningSlide) async {
        library.clear()
        session.showingVideo = false
        session.learningSlide = slide
        defer { session.learningSlide = nil }
        do { try await Task.sleep(for: .seconds(LearningSchedule.durationSeconds)) }
        catch { return }
    }

    @MainActor private func showCamera(_ camera: PublicCamera) async {
        library.clear()
        session.cameraIsPlaying = false
        session.camera = camera
        defer {
            session.camera = nil
            session.cameraIsPlaying = false
        }

        let clock = ContinuousClock()
        let loadDeadline = clock.now.advanced(by: .seconds(14))
        while session.camera != nil && !session.cameraIsPlaying && !Task.isCancelled && clock.now < loadDeadline {
            do { try await Task.sleep(for: .milliseconds(100)) } catch { return }
        }
        guard session.camera != nil, session.cameraIsPlaying, !Task.isCancelled else { return }

        let end = clock.now.advanced(by: .seconds(DisplayTiming.camera(cameraSeconds)))
        while session.camera != nil && !Task.isCancelled && clock.now < end {
            do { try await clock.sleep(until: min(end, clock.now.advanced(by: .milliseconds(100)))) }
            catch { return }
        }
    }
}

final class Session: ObservableObject {
    @Published var background: PhotoTheme?
    @Published var learningSlide: LearningSlide?
    @Published var camera: PublicCamera?
    @Published var cameraIsPlaying = false
    @Published var showingVideo = false
    @Published var running = false
    @Published var overnight = false
    @Published var busy = false
    @Published var events: [EKEvent] = []
    @Published var start = Date()
    @Published var page = 0

}


// No transport controls and no interception of the slideshow's click-to-exit gesture.
private struct AlbumVideoSurface: NSViewRepresentable {
    let player: AVPlayer

    func makeNSView(context: Context) -> VideoView {
        let view = VideoView()
        view.wantsLayer = true
        (view.layer as? AVPlayerLayer)?.videoGravity = .resizeAspect
        (view.layer as? AVPlayerLayer)?.player = player
        return view
    }

    func updateNSView(_ view: VideoView, context: Context) {
        (view.layer as? AVPlayerLayer)?.player = player
    }

    static func dismantleNSView(_ view: VideoView, coordinator: ()) {
        (view.layer as? AVPlayerLayer)?.player = nil
    }

    final class VideoView: NSView {
        override func makeBackingLayer() -> CALayer { AVPlayerLayer() }
        override func hitTest(_ point: NSPoint) -> NSView? { nil }
    }
}
