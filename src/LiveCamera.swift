import AppKit
import Foundation
import SwiftUI
import WebKit

struct PublicCamera: Identifiable {
    enum Feed {
        case snapshot(URL)
        case youtube(String)
    }

    let id: String
    let place: String
    let credit: String
    let source: URL
    let feed: Feed

    static let all: [Self] = [
        .init(id: "yellowstone", place: "Yellowstone National Park, USA",
              credit: "National Park Service · Refreshing camera image",
              source: URL(string: "https://www.nps.gov/yell/learn/photosmultimedia/webcams.htm")!,
              feed: .snapshot(URL(string: "https://www.nps.gov/webcams-yell/mammoth_parade.jpg")!)),
        .init(id: "tokyo", place: "Shibuya, Tokyo, Japan",
              credit: "Shibuya Television · YouTube",
              source: URL(string: "https://www.youtube.com/watch?v=EH2k3wX-O4w")!,
              feed: .youtube("EH2k3wX-O4w")),
        .init(id: "rovaniemi", place: "Santa Claus Village, Finland",
              credit: "City of Rovaniemi · YouTube",
              source: URL(string: "https://www.youtube.com/watch?v=LfY3ThzoXlw")!,
              feed: .youtube("LfY3ThzoXlw")),
        .init(id: "wilhelma", place: "Wilhelma Botanical Garden, Germany",
              credit: "Wilhelma · Refreshing garden image",
              source: URL(string: "https://www.wilhelma.de/aktuelles/webcam")!,
              feed: .snapshot(URL(string: "https://www.wilhelma.de/fileadmin/webcam/webcam02.jpg")!)),
        .init(id: "panama-hummingbirds", place: "Tropical Hummingbirds, Panama",
              credit: "Cornell Lab Bird Cams · Canopy Tower · YouTube",
              source: URL(string: "https://www.allaboutbirds.org/cams/panama-hummingbird-feeders/")!,
              feed: .youtube("0xFARCdZ3vA")),
        .init(id: "ludwigsburg", place: "Blooming Baroque Gardens, Germany",
              credit: "Blooming Baroque · Daytime camera image",
              source: URL(string: "https://www.blueba.de/en/webcam.html")!,
              feed: .snapshot(URL(string: "https://www.blueba.de/Aktuell/livepic.jpg")!)),
        .init(id: "cornell-garden", place: "Cornell Bird Feeding Garden, USA",
              credit: "Cornell Lab Bird Cams · YouTube",
              source: URL(string: "https://www.allaboutbirds.org/cams/cornell-lab-feederwatch/")!,
              feed: .youtube("x10vL6_47Dw")),
        .init(id: "redwood-prairie", place: "Elk Prairie, Redwood National and State Parks, USA",
              credit: "National Park Service · Refreshing camera image",
              source: URL(string: "https://www.nps.gov/media/webcam/view.htm?id=7553A227-AAEA-6A87-2496155B0FB5BE97")!,
              feed: .snapshot(URL(string: "https://www.nps.gov/webcams-redw/Elk_Prairie.jpg")!)),
        .init(id: "alnwick-woodland", place: "Alnwick Garden Woodland, England",
              credit: "The Alnwick Garden · YouTube",
              source: URL(string: "https://www.alnwickgarden.com/2026/09/24/climate-action-hub-installs-wildlife-cameras/")!,
              feed: .youtube("UUh2v4ZEd8g")),
        .init(id: "glacier-lake", place: "Lake McDonald, Glacier National Park, USA",
              credit: "National Park Service · Refreshing camera image",
              source: URL(string: "https://www.nps.gov/media/webcam/view.htm?id=81B4690A-1DD8-B71B-0B2D069E1CB02E6A")!,
              feed: .snapshot(URL(string: "https://www.nps.gov/webcams-glac/LakeMcDonald1.jpg")!)),
        .init(id: "iss-earth", place: "Earth from the International Space Station",
              credit: "NASA · External ISS camera · YouTube",
              source: URL(string: "https://eol.jsc.nasa.gov/ESRS/HDEV/")!,
              feed: .youtube("ROboUHfPUrU")),
        .init(id: "niagara-falls", place: "Niagara Falls, Canada / USA",
              credit: "EarthCam · Fallsview Casino Resort · YouTube",
              source: URL(string: "https://www.youtube.com/watch?v=gIv9J38Dax8")!,
              feed: .youtube("gIv9J38Dax8")),
        .init(id: "waikiki-beach", place: "Waikiki Beach, Hawaii, USA",
              credit: "EarthCam · Hilton Waikiki Beach · YouTube",
              source: URL(string: "https://www.youtube.com/watch?v=z_Dn0wGfGSU")!,
              feed: .youtube("z_Dn0wGfGSU")),
        .init(id: "goes-earth", place: "Planet Earth from GOES-19",
              credit: "NOAA NESDIS / STAR · CIRA/RAMMB GeoColor · Updated satellite image",
              source: URL(string: "https://www.star.nesdis.noaa.gov/GOES/fulldisk.php?sat=G19")!,
              feed: .snapshot(URL(string: "https://cdn.star.nesdis.noaa.gov/GOES19/ABI/FD/GEOCOLOR/1808x1808.jpg")!)),
        .init(id: "rhine-falls", place: "Rhine Falls, Switzerland",
              credit: "Schaffhauserland Tourismus · Rhine Falls Boat Tours · YouTube",
              source: URL(string: "https://rhyfall-maendli.ch/en/travel-planning/livecam/")!,
              feed: .youtube("h7RChRwe2mM")),
        .init(id: "malaquite-beach", place: "Malaquite Beach, Padre Island, Texas, USA",
              credit: "National Park Service · Refreshing beach image",
              source: URL(string: "https://www.nps.gov/media/webcam/view.htm?id=81B467E2-1DD8-B71B-0B91DCA0B089397B")!,
              feed: .snapshot(URL(string: "https://www.nps.gov/webcams-pais/camera.jpg")!))
    ]
}

enum CameraStatus: Equatable {
    case loading, playing, unavailable
}

struct PublicCameraView: View {
    let camera: PublicCamera
    let closeTitle: String
    let onStatus: (CameraStatus) -> Void
    let close: () -> Void

    @State private var status: CameraStatus = .loading
    @State private var frame: NSImage?

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text(camera.place).font(.title2.bold())
                    Link(camera.credit, destination: camera.source).font(.caption)
                }
                Spacer()
                Button(closeTitle, action: close)
            }
            if status == .unavailable {
                Text("This camera is unavailable right now.")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                switch camera.feed {
                case .snapshot:
                    if let frame {
                        Image(nsImage: frame).resizable().scaledToFit()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        ProgressView("Loading camera…").frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                case .youtube(let video):
                    CameraPlayer(video: video, setStatus: report)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
        }
        .padding(20)
        .background(Color.black)
        .environment(\.colorScheme, .dark)
        .task {
            do { try await Task.sleep(for: .seconds(12)) } catch { return }
            if status == .loading { report(.unavailable) }
        }
        .task {
            if case .snapshot(let url) = camera.feed { await refresh(url) }
        }
    }

    private func report(_ newStatus: CameraStatus) {
        guard status != .unavailable else { return }
        status = newStatus
        onStatus(newStatus)
    }

    @MainActor private func refresh(_ url: URL) async {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 8
        configuration.timeoutIntervalForResource = 10
        let session = URLSession(configuration: configuration)
        defer { session.invalidateAndCancel() }

        while !Task.isCancelled && status != .unavailable {
            do {
                let (bytes, response) = try await session.data(
                    for: URLRequest(url: url, cachePolicy: .reloadIgnoringLocalCacheData))
                guard !Task.isCancelled else { return }
                guard let http = response as? HTTPURLResponse, http.statusCode == 200,
                      http.mimeType == "image/jpeg", bytes.count <= 5_000_000,
                      let picture = NSImage(data: bytes)
                else {
                    if frame == nil { report(.unavailable) }
                    return
                }
                frame = picture
                report(.playing)
            } catch {
                guard !Task.isCancelled else { return }
                if frame == nil { report(.unavailable) }
                return
            }
            do { try await Task.sleep(for: .seconds(30)) } catch { return }
        }
    }
}

private struct CameraPlayer: NSViewRepresentable {
    let video: String
    let setStatus: (CameraStatus) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(setStatus: setStatus) }

    func makeNSView(context: Context) -> WKWebView {
        let configuration = WKWebViewConfiguration()
        configuration.websiteDataStore = .nonPersistent()
        configuration.mediaTypesRequiringUserActionForPlayback = []
        configuration.userContentController.add(context.coordinator, name: "cameraStatus")
        let web = WKWebView(frame: .zero, configuration: configuration)
        web.navigationDelegate = context.coordinator
        let identifier = Bundle.main.bundleIdentifier ?? "local.calendar-photo-display"
        let origin = URL(string: "https://\(identifier.lowercased())/")!
        let html = """
            <!doctype html><meta charset="utf-8">
            <meta name="referrer" content="strict-origin-when-cross-origin">
            <style>html,body,#player{width:100%;height:100%;margin:0;background:#000}</style>
            <div id="player"></div>
            <script>
            function notify(value) { window.webkit.messageHandlers.cameraStatus.postMessage(value); }
            function onYouTubeIframeAPIReady() {
              new YT.Player('player', {
                width:'100%',height:'100%',videoId:'\(video)',
                playerVars:{autoplay:0,playsinline:1,rel:0},
                events:{
                  onReady:function(e){ e.target.mute(); e.target.playVideo(); },
                  onStateChange:function(e){ if(e.data === YT.PlayerState.PLAYING) notify('playing'); },
                  onError:function(){ notify('unavailable'); },
                  onAutoplayBlocked:function(){ notify('unavailable'); }
                }
              });
            }
            </script><script src="https://www.youtube.com/iframe_api"></script>
            """
        web.loadHTMLString(html, baseURL: origin)
        return web
    }

    func updateNSView(_ web: WKWebView, context: Context) {
        context.coordinator.setStatus = setStatus
    }

    static func dismantleNSView(_ web: WKWebView, coordinator: Coordinator) {
        web.stopLoading()
        web.navigationDelegate = nil
        web.configuration.userContentController.removeScriptMessageHandler(forName: "cameraStatus")
        web.loadHTMLString("", baseURL: nil)
    }

    final class Coordinator: NSObject, WKScriptMessageHandler, WKNavigationDelegate {
        var setStatus: (CameraStatus) -> Void
        init(setStatus: @escaping (CameraStatus) -> Void) { self.setStatus = setStatus }

        func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
            guard message.frameInfo.isMainFrame, let status = message.body as? String else { return }
            if status == "playing" { setStatus(.playing) }
            if status == "unavailable" { setStatus(.unavailable) }
        }

        func webView(_ webView: WKWebView, decidePolicyFor navigationAction: WKNavigationAction,
                     decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
            if navigationAction.targetFrame == nil || navigationAction.navigationType == .linkActivated {
                decisionHandler(.cancel)
            } else {
                decisionHandler(.allow)
            }
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!,
                     withError error: Error) {
            setStatus(.unavailable)
        }
    }
}
