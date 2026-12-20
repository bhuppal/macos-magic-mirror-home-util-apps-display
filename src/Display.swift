import AppKit
import EventKit
import Photos
import SwiftUI

@main
struct DisplayApp: App {
    var body: some Scene {
        Window("Calendar Photo Display", id: "display") {
            Display()
                .frame(minWidth: 660, minHeight: 510)
        }
        .defaultSize(width: 900, height: 655)
    }
}

struct Display: View {
    @StateObject private var library = Library()
    @AppStorage("seconds") private var seconds = 60
    @AppStorage("randomThemes") private var randomThemes = true
    @AppStorage("photoTheme") private var theme = PhotoTheme.space
    @StateObject private var session = Session()
    @AppStorage("publicCamerasEnabled") private var publicCamerasEnabled = false
    @State private var cameraPreview: PublicCamera?

    var body: some View {
        Group {
            if session.running {
                ZStack {
                    Color.black.ignoresSafeArea()
                    if let camera = session.camera {
                        PublicCameraView(camera: camera, closeTitle: "Skip Camera") { status in
                            if session.camera?.id == camera.id, status == .unavailable {
                                session.camera = nil
                            }
                        } close: {
                            session.camera = nil
                        }
                        .id(camera.id)
                    } else {
                        Group {
                            if let image = library.image {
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
                .task { await cycle() }
            } else {
                setup
            }
        }
        .onReceive(
            NotificationCenter.default.publisher(for: NSWindow.didExitFullScreenNotification)
        ) { _ in
            session.running = false
            session.camera = nil
            library.clear()
        }
        .sheet(item: $cameraPreview) { camera in
            PublicCameraView(camera: camera, closeTitle: "Done", onStatus: { _ in }) {
                cameraPreview = nil
            }
            .frame(width: 680, height: 450)
        }
    }

    private enum Section: String, CaseIterable, Identifiable {
        case display = "Display"
        case calendars = "Calendars"
        case albums = "Albums"
        case settings = "Settings"

        var id: Self { self }

        var icon: String {
            switch self {
            case .display: "play.rectangle"
            case .calendars: "calendar"
            case .albums: "photo.on.rectangle"
            case .settings: "slider.horizontal.3"
            }
        }

        var subtitle: String {
            switch self {
            case .display: "Preview the calendar and get your display ready."
            case .calendars: "Choose which calendars appear on the month view."
            case .albums: "Choose a dedicated album from Apple Photos."
            case .settings: "Set the time per screen and the photo background."
            }
        }
    }

    @State private var section: Section = .display
    private let accent = Color(red: 0.40, green: 0.90, blue: 0.67)
    private let panel = Color(red: 0.10, green: 0.11, blue: 0.13)

    private var setup: some View {
        let hint = library.startHint
        return VStack(spacing: 0) {
            HStack(spacing: 0) {
                sidebar
                Divider()
                ScrollView {
                    VStack(alignment: .leading, spacing: 20) {
                        pageHeader
                        switch section {
                        case .display: preview
                        case .calendars: calendarSettings
                        case .albums: albumSettings
                        case .settings: playbackSettings
                        }
                        if !library.status.isEmpty {
                            Label(library.status, systemImage: "info.circle")
                                .font(.callout)
                                .foregroundStyle(.orange)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }
                    .frame(maxWidth: 920, alignment: .leading)
                    .padding(24)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .background(panel)
            }
            Divider()
            playbackBar(hint: hint)
        }
        .background(Color(red: 0.07, green: 0.08, blue: 0.10))
        .environment(\.colorScheme, .dark)
    }

    private var sidebar: some View {
        VStack(alignment: .leading, spacing: 7) {
            Label("Calendar Photo\nDisplay", systemImage: "rectangle.stack.fill")
                .font(.headline)
                .foregroundStyle(accent)
                .padding(.bottom, 18)
                .accessibilityAddTraits(.isHeader)
            ForEach(Section.allCases) { item in
                Button {
                    section = item
                } label: {
                    Label(item.rawValue, systemImage: item.icon)
                        .font(.system(size: 14, weight: section == item ? .semibold : .medium))
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 11)
                        .padding(.vertical, 10)
                        .foregroundStyle(section == item ? accent : Color.primary)
                        .background(
                            section == item ? accent.opacity(0.14) : .clear,
                            in: RoundedRectangle(cornerRadius: 8)
                        )
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(section == item ? [.isSelected] : [])
            }
            Spacer(minLength: 8)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 24)
        .frame(width: 163)
    }

    private var pageHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(section.rawValue)
                .font(.system(size: 34, weight: .bold))
                .accessibilityAddTraits(.isHeader)
            Text(section.subtitle).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(
            LinearGradient(
                colors: [accent.opacity(0.23), accent.opacity(0.04)],
                startPoint: .topLeading, endPoint: .bottomTrailing),
            in: RoundedRectangle(cornerRadius: 14)
        )
    }

    private var preview: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Calendar preview", systemImage: "eye")
                .font(.headline)
            Text("Month layout only. Personal events and photos aren’t shown in setup.")
                .font(.callout)
                .foregroundStyle(.secondary)
            TimelineView(.everyMinute) { clock in
                MonthView(today: clock.date, events: [], page: 0)
                    .environment(\.colorScheme, usesLightMode(at: clock.date) ? .light : .dark)
            }
            .frame(height: 270)
            .clipShape(RoundedRectangle(cornerRadius: 12))
            connectButton
        }
    }

    private var calendarSettings: some View {
        VStack(alignment: .leading, spacing: 13) {
            if library.calendars.isEmpty {
                Text("Connect to load your available calendars.").foregroundStyle(.secondary)
            }
            ForEach(library.calendars, id: \.calendarIdentifier) { item in
                let id = item.calendarIdentifier
                Toggle(
                    item.title + " · " + item.source.title,
                    isOn: Binding(
                        get: { library.selected.contains(id) },
                        set: { enabled in
                            if enabled {
                                library.selected.insert(id)
                            } else {
                                library.selected.remove(id)
                            }
                        })
                )
            }
            connectButton
            Text("Calendar Full Access lets this app read events. It never edits them.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }

    private var albumSettings: some View {
        VStack(alignment: .leading, spacing: 13) {
            Picker("Photos album", selection: $library.album) {
                Text("Choose a dedicated album").tag("")
                ForEach(library.albums, id: \.localIdentifier) { album in
                    Text(album.localizedTitle ?? "Untitled").tag(album.localIdentifier)
                }
            }
            .disabled(library.albums.isEmpty)
            connectButton
        }
    }

    private var playbackSettings: some View {
        VStack(alignment: .leading, spacing: 14) {
            Stepper("Seconds per screen: \(seconds)", value: $seconds, in: 5...3600, step: 5)
            Toggle("Random theme for each photo", isOn: $randomThemes)
            if !randomThemes {
                Picker("Photo background", selection: $theme) {
                    ForEach(PhotoTheme.allCases, id: \.self) { option in
                        Text(option.rawValue).tag(option)
                    }
                }
                .pickerStyle(.segmented)
            }
            Divider()
            Toggle("World Cameras", isOn: $publicCamerasEnabled)
            Text("At the next slide change after every 15 minutes, show a public camera for up to 45 seconds. Video starts muted.")
                .font(.callout)
                .foregroundStyle(.secondary)
            if publicCamerasEnabled {
                Text("YouTube may show ads or change what’s playing. These are public, unfiltered feeds.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                ForEach(PublicCamera.all) { camera in
                    Button("Preview: " + camera.place) { cameraPreview = camera }
                }
            }
            Text("Calendar: light from 7:00 AM to 5:00 PM, dark at other times.")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }

    private var connectButton: some View {
        Button(session.busy ? "Connecting…" : "Connect Calendars and Photos") {
            session.busy = true
            Task {
                await library.connect()
                session.busy = false
            }
        }
        .disabled(session.busy)
    }

    private func playbackBar(hint: String?) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "rectangle.on.rectangle")
                .font(.title3)
                .foregroundStyle(accent)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text("Calendar + Photos").font(.headline)
                Text(hint ?? "\(seconds) sec per screen · Click or press Esc to exit")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 12)
            Button {
                if let reason = library.startHint {
                    library.status = reason
                    return
                }
                UserDefaults.standard.set(Array(library.selected), forKey: "calendars")
                UserDefaults.standard.set(library.album, forKey: "album")
                library.status = ""
                session.running = true
                if let window = NSApp.keyWindow, !window.styleMask.contains(.fullScreen) {
                    window.toggleFullScreen(nil)
                }
            } label: {
                Label("Start Full Screen", systemImage: "play.fill")
            }
            .buttonStyle(.borderedProminent)
            .tint(accent)
            .foregroundStyle(Color.black)
            .disabled(session.busy || hint != nil)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
    }

    private func stop() {
        session.camera = nil
        session.running = false
        library.clear()
        if let window = NSApp.keyWindow, window.styleMask.contains(.fullScreen) {
            window.toggleFullScreen(nil)
        }
    }

    @MainActor private func cycle() async {
        session.page = 0
        var rotation = Rotation()
        var cameras = CameraSchedule()
        let clock = ContinuousClock()
        let startedAt = clock.now
        while !Task.isCancelled {
            if publicCamerasEnabled, let next = cameras.take(at: startedAt.duration(to: clock.now), count: PublicCamera.all.count) {
                await showCamera(PublicCamera.all[next])
            }
            guard !Task.isCancelled else { return }
            session.start = Date()
            session.events = library.events(at: session.start)
            library.clear()
            for tick in 1...seconds {
                do { try await Task.sleep(for: .seconds(1)) } catch { return }
                if !Calendar.current.isDateInToday(session.start) {
                    session.start = Date()
                    session.events = library.events(at: session.start)
                    session.page = 0
                } else if tick % min(8, seconds / 2) == 0 && tick < seconds {
                    session.page += 1
                }
            }
            if publicCamerasEnabled, let next = cameras.take(at: startedAt.duration(to: clock.now), count: PublicCamera.all.count) {
                await showCamera(PublicCamera.all[next])
            }
            guard !Task.isCancelled else { return }
            let photos = library.photos()
            rotation.advance(count: photos?.count ?? 0)
            if let index = rotation.photoIndex, let photos {
                if randomThemes {
                    session.background = PhotoTheme.allCases.filter {
                        $0 != .plain && $0 != session.background
                    }.randomElement()
                }
                library.load(photos.object(at: index))
                do { try await Task.sleep(for: .seconds(seconds)) } catch { return }
                rotation.advance(count: photos.count)
            }
        }
    }

    @MainActor private func showCamera(_ camera: PublicCamera) async {
        library.clear()
        session.camera = camera
        defer { session.camera = nil }

        let clock = ContinuousClock()
        let deadline = clock.now.advanced(by: .seconds(45))
        while session.camera != nil && !Task.isCancelled && clock.now < deadline {
            do { try await Task.sleep(for: .milliseconds(200)) } catch { return }
        }
    }
}

final class Session: ObservableObject {
    @Published var background: PhotoTheme?
    @Published var camera: PublicCamera?
    @Published var running = false
    @Published var busy = false
    @Published var events: [EKEvent] = []
    @Published var start = Date()
    @Published var page = 0

}
