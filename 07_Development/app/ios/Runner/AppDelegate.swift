import AVFoundation
import AVKit
import Flutter
import ImageIO
import PDFKit
import QuickLook
import QuickLookThumbnailing
import UIKit
import UserNotifications
import WebKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    // flutter_local_notifications (lib/core/services/local_notify.dart): FlutterAppDelegate is the notification
    // centre's delegate and hands willPresent / didReceive on to the plugin (its README, iOS "General setup").
    UNUserNotificationCenter.current().delegate = self
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  // Scene lifecycle (required when built with the iOS 27 SDK): the engine is
  // created with the scene, so plugins register here rather than at launch.
  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PlixAppIcon") {
      AppIconChannel.register(messenger: registrar.messenger())
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PlixQuickLook") {
      QuickLookChannel.register(messenger: registrar.messenger())
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PlixClipboard") {
      ClipboardChannel.register(messenger: registrar.messenger())
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PlixSlides") {
      SlidesChannel.register(messenger: registrar.messenger())
    }
    if let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "PlixConvert") {
      ConvertChannel.register(messenger: registrar.messenger())
    }
  }
}

/// Any common document → PDF, on the phone (lib/core/services/document_converter.dart). No server, no AI: iOS's own
/// WebKit draws the file (Word, PowerPoint, Excel, Keynote, Pages, Numbers through the same built-in converter
/// QuickLook and Safari use) and UIKit's print renderer cuts it into pages.
/// `toPdf({path, outPath})` → `{pages: Int}`; errors: `unsupported` (iOS can't draw it), `timeout` (30 s), `failed`,
/// `busy` (one conversion at a time), `bad_args`. The input file is only read, never changed.
/// `extensions` → the extensions it takes.
enum ConvertChannel {
  private static var running: DocumentPdfConverter?

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "plix/convert", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      DispatchQueue.main.async {
        switch call.method {
        case "extensions":
          result(Array(DocumentPdfConverter.supported).sorted())
        case "toPdf":
          guard let args = call.arguments as? [String: Any],
                let path = args["path"] as? String, !path.isEmpty,
                let outPath = args["outPath"] as? String, !outPath.isEmpty
          else {
            result(FlutterError(code: "bad_args", message: "toPdf needs path and outPath", details: nil))
            return
          }
          guard running == nil else {
            result(FlutterError(code: "busy", message: "A file is already being converted", details: nil))
            return
          }
          let converter = DocumentPdfConverter(input: URL(fileURLWithPath: path), output: URL(fileURLWithPath: outPath))
          running = converter
          converter.start { outcome in
            if running === converter { running = nil }
            switch outcome {
            case .success(let pages):
              result(["pages": pages])
            case .failure(let failure):
              result(FlutterError(code: failure.code, message: failure.message, details: nil))
            }
          }
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }
}

// MARK: - Document conversion begin (UIKit + WebKit only, no Flutter: a simulator harness compiles this part alone)
/// Draws one file in an offscreen WKWebView and writes it out as a paginated PDF (A4 portrait; slides A4 landscape).
/// Plain text and RTF skip the web view: UIKit lays them out straight onto pages. Main thread only.
final class DocumentPdfConverter: NSObject, WKNavigationDelegate {
  enum Failure: Error {
    case unsupported
    case failed(String)
    case timeout

    var code: String {
      switch self {
      case .unsupported: return "unsupported"
      case .failed: return "failed"
      case .timeout: return "timeout"
      }
    }

    var message: String {
      switch self {
      case .unsupported: return "iOS can't draw this kind of file"
      case .failed(let why): return why
      case .timeout: return "The file took too long to draw"
      }
    }
  }

  /// What iOS can draw. Office and iWork go through WebKit's built-in document preview (as in Safari and QuickLook).
  static let supported: Set<String> = [
    "doc", "docx", "ppt", "pptx", "pps", "ppsx", "xls", "xlsx", "key", "pages", "numbers",
    "rtf", "txt", "text", "html", "htm", "csv",
  ]
  static let slideTypes: Set<String> = ["ppt", "pptx", "pps", "ppsx", "key"]
  static let a4 = CGSize(width: 595.28, height: 841.89)
  /// One more than a document holds (DocLimits.maxPages): the import check then says "more than 300 pages".
  static let maxPages = 301

  private let input: URL
  private let output: URL
  private let timeout: TimeInterval
  private var completion: ((Result<Int, Failure>) -> Void)?
  private var webView: WKWebView?
  private var deadline: Timer?
  private var settling = false

  init(input: URL, output: URL, timeout: TimeInterval = 30) {
    self.input = input
    self.output = output
    self.timeout = timeout
  }

  private var ext: String { input.pathExtension.lowercased() }
  private var isSlides: Bool { Self.slideTypes.contains(ext) }
  private var paper: CGRect {
    CGRect(origin: .zero, size: isSlides ? CGSize(width: Self.a4.height, height: Self.a4.width) : Self.a4)
  }

  func start(_ completion: @escaping (Result<Int, Failure>) -> Void) {
    self.completion = completion
    guard Self.supported.contains(ext) else { return finish(.failure(.unsupported)) }
    guard FileManager.default.isReadableFile(atPath: input.path) else { return finish(.failure(.failed("unreadable"))) }
    deadline = Timer.scheduledTimer(withTimeInterval: timeout, repeats: false) { [weak self] _ in
      self?.finish(.failure(.timeout))
    }
    switch ext {
    case "txt", "text", "rtf":
      renderText()
    case "csv":
      guard let html = Self.csvTable(input) else { return finish(.failure(.failed("unreadable"))) }
      makeWebView().loadHTMLString(html, baseURL: nil)
    default:
      makeWebView().loadFileURL(input, allowingReadAccessTo: input.deletingLastPathComponent())
    }
  }

  private func makeWebView() -> WKWebView {
    let config = WKWebViewConfiguration()
    config.websiteDataStore = .nonPersistent()
    // the file's own scripts don't run (our measuring script still does)
    config.defaultWebpagePreferences.allowsContentJavaScript = false
    // offscreen but in a window, so WebKit lays it out and paints as it would on screen
    let web = WKWebView(frame: CGRect(origin: CGPoint(x: -20_000, y: 0), size: paper.size), configuration: config)
    web.isUserInteractionEnabled = false
    web.navigationDelegate = self
    Self.hostView()?.addSubview(web)
    webView = web
    return web
  }

  private static func hostView() -> UIView? {
    let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }
    return windows.first { $0.isKeyWindow } ?? windows.first
  }

  // MARK: Loading

  func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
    // the file itself loads; links and forms inside it don't go anywhere
    decisionHandler(action.navigationType == .other ? .allow : .cancel)
  }

  func webView(_ webView: WKWebView, decidePolicyFor response: WKNavigationResponse, decisionHandler: @escaping (WKNavigationResponsePolicy) -> Void) {
    if response.isForMainFrame && !response.canShowMIMEType {
      decisionHandler(.cancel)
      return finish(.failure(.unsupported))
    }
    decisionHandler(.allow)
  }

  func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
    guard !settling else { return }
    settling = true
    settle(lastHeight: -1, polls: 0)
  }

  func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
    finish(.failure(.failed(error.localizedDescription)))
  }

  func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
    finish(.failure(.failed(error.localizedDescription)))
  }

  func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
    finish(.failure(.failed("web content process ended")))
  }

  /// didFinish can arrive before a converted Office page has finished laying out: poll until the page height holds
  /// still (at least ~0.9 s, at most ~7.5 s), then make sure something is actually there.
  private func settle(lastHeight: Double, polls: Int) {
    DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { [weak self] in
      guard let self, let web = self.webView, self.completion != nil else { return }
      let js = """
      [document.readyState === 'complete' ? 1 : 0, document.documentElement.scrollHeight,
       document.body ? document.body.innerText.trim().length : 0,
       document.querySelectorAll('img,svg,canvas,object,embed').length]
      """
      web.evaluateJavaScript(js) { value, _ in
        guard self.completion != nil else { return }
        let v = (value as? [NSNumber])?.map(\.doubleValue) ?? [1, 0, 0, 0]
        let height = v[1]
        let still = v[0] == 1 && height == lastHeight
        guard (still && polls >= 2) || polls >= 25 else {
          return self.settle(lastHeight: height, polls: polls + 1)
        }
        if height < 4 || (v[2] == 0 && v[3] == 0) {
          return self.finish(.failure(.failed("nothing drawn")))
        }
        self.paginate(web)
      }
    }
  }

  // MARK: Pages

  private func paginate(_ web: WKWebView) {
    guard isSlides else {
      guard ["doc", "docx", "pages"].contains(ext) else { return render(web.viewPrintFormatter()) }
      // A Word page comes out of the converter at its own width (612 pt for Letter). WebKit prints at 1.25× the
      // printable width and shrinks to fit, which left the text in the left two-thirds of each A4 page: zoom the
      // page up to that print width so it fills the page at about its real size.
      let printWidth = paper.width * 1.25
      let js = "(function(){var w=document.documentElement.scrollWidth;var z=\(printWidth)/w;if(z>1.02&&z<2){document.documentElement.style.zoom=z;}return z;})()"
      web.evaluateJavaScript(js) { _, _ in
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
          guard self.completion != nil else { return }
          self.render(web.viewPrintFormatter())
        }
      }
      return
    }
    // A presentation comes out of WebKit's converter as one `div.slide` per slide, stacked: one PDF page each, at
    // the slide's own size, so a slide is never cut in two. No slides found (Keynote, or the markup changed): the
    // landscape print path instead.
    let js = """
    (function(){
      var st=document.createElement('style');st.textContent='.loading-slide{display:none!important}';document.head.appendChild(st);
      var out=[];document.querySelectorAll('div.slide').forEach(function(e){var r=e.getBoundingClientRect();
        if(r.width>=50&&r.height>=50)out.push([r.left+window.scrollX,r.top+window.scrollY,r.width,r.height]);});
      return out;})()
    """
    web.evaluateJavaScript(js) { value, _ in
      guard self.completion != nil else { return }
      let rects = ((value as? [[NSNumber]]) ?? []).compactMap { v -> CGRect? in
        v.count == 4 ? CGRect(x: v[0].doubleValue, y: v[1].doubleValue, width: v[2].doubleValue, height: v[3].doubleValue) : nil
      }
      guard !rects.isEmpty else { return self.render(web.viewPrintFormatter()) }
      self.slidePages(web, rects: Array(rects.prefix(Self.maxPages)), into: PDFDocument())
    }
  }

  /// One createPDF per slide rect, in order, gathered into one document.
  private func slidePages(_ web: WKWebView, rects: [CGRect], into doc: PDFDocument) {
    guard completion != nil else { return }
    guard let rect = rects.first else {
      let part = output.appendingPathExtension("part")
      try? FileManager.default.createDirectory(at: output.deletingLastPathComponent(), withIntermediateDirectories: true)
      guard doc.pageCount > 0, doc.write(to: part) else { return render(web.viewPrintFormatter()) }
      return write(part)
    }
    let config = WKPDFConfiguration()
    config.rect = rect
    web.createPDF(configuration: config) { result in
      guard self.completion != nil else { return }
      guard case .success(let data) = result, let one = PDFDocument(data: data), let page = one.page(at: 0) else {
        return self.render(web.viewPrintFormatter()) // a slide wouldn't draw: fall back to the print path
      }
      doc.insert(page, at: doc.pageCount)
      self.slidePages(web, rects: Array(rects.dropFirst()), into: doc)
    }
  }

  private func renderText() {
    let text: NSAttributedString
    if ext == "rtf" {
      guard let a = try? NSAttributedString(url: input, options: [.documentType: NSAttributedString.DocumentType.rtf], documentAttributes: nil)
      else { return finish(.failure(.failed("unreadable rtf"))) }
      text = a
    } else {
      guard let s = Self.readText(input) else { return finish(.failure(.failed("unreadable text"))) }
      text = NSAttributedString(string: s, attributes: [.font: UIFont.systemFont(ofSize: 11), .foregroundColor: UIColor.black])
    }
    guard !text.string.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return finish(.failure(.failed("empty"))) }
    render(UISimpleTextPrintFormatter(attributedText: text))
  }

  /// UIPrintPageRenderer cuts the formatter's content into pages of [paper] with a margin; each page is drawn into a
  /// PDF context. Written to a .part file and moved into place, so a failure never leaves a half PDF at outPath.
  private func render(_ formatter: UIPrintFormatter) {
    let paper = self.paper
    // Word and Pages bring their own side margins in the converted page; everything else gets half an inch
    let wordLike = ["doc", "docx", "pages"].contains(ext)
    let marginX: CGFloat = isSlides ? 18 : (wordLike ? 0 : 36)
    let marginY: CGFloat = isSlides ? 18 : 36
    let renderer = UIPrintPageRenderer()
    renderer.addPrintFormatter(formatter, startingAtPageAt: 0)
    renderer.setValue(NSValue(cgRect: paper), forKey: "paperRect")
    renderer.setValue(NSValue(cgRect: paper.insetBy(dx: marginX, dy: marginY)), forKey: "printableRect")
    let count = min(renderer.numberOfPages, Self.maxPages)
    guard count > 0 else { return finish(.failure(.failed("no pages"))) }
    let fm = FileManager.default
    let part = output.appendingPathExtension("part")
    try? fm.removeItem(at: part)
    try? fm.createDirectory(at: output.deletingLastPathComponent(), withIntermediateDirectories: true)
    renderer.prepare(forDrawingPages: NSRange(location: 0, length: count))
    guard UIGraphicsBeginPDFContextToFile(part.path, paper, [kCGPDFContextCreator as String: "Plix"]) else {
      return finish(.failure(.failed("pdf context")))
    }
    for i in 0..<count {
      UIGraphicsBeginPDFPage()
      renderer.drawPage(at: i, in: UIGraphicsGetPDFContextBounds())
    }
    UIGraphicsEndPDFContext()
    write(part)
  }

  private func write(_ part: URL) {
    let fm = FileManager.default
    do {
      try? fm.removeItem(at: output)
      try fm.moveItem(at: part, to: output)
    } catch {
      return finish(.failure(.failed("couldn't write the PDF")))
    }
    guard let doc = CGPDFDocument(output as CFURL), doc.numberOfPages > 0 else {
      return finish(.failure(.failed("empty PDF")))
    }
    finish(.success(doc.numberOfPages))
  }

  // MARK: Text helpers

  static func readText(_ url: URL) -> String? {
    var enc = String.Encoding.utf8
    if let s = try? String(contentsOf: url, usedEncoding: &enc) { return s }
    if let s = try? String(contentsOf: url, encoding: .utf8) { return s }
    return try? String(contentsOf: url, encoding: .windowsCP1252)
  }

  /// A CSV as a plain bordered table (quoted fields, "" escapes; the first row bold). Up to 20,000 rows.
  static func csvTable(_ url: URL) -> String? {
    guard let text = readText(url) else { return nil }
    func esc(_ s: String) -> String {
      s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;").replacingOccurrences(of: ">", with: "&gt;")
    }
    var rows: [[String]] = []
    var row: [String] = []
    var field = ""
    var quoted = false
    let chars = Array(text)
    var i = 0
    while i < chars.count && rows.count < 20_000 {
      let c = chars[i]
      if quoted {
        if c == "\"" {
          if i + 1 < chars.count && chars[i + 1] == "\"" { field.append("\""); i += 1 } else { quoted = false }
        } else {
          field.append(c)
        }
      } else if c == "\"" {
        quoted = true
      } else if c == "," {
        row.append(field); field = ""
      } else if c == "\n" || c == "\r\n" || c == "\r" {
        row.append(field); rows.append(row); row = []; field = ""
      } else {
        field.append(c)
      }
      i += 1
    }
    if !field.isEmpty || !row.isEmpty { row.append(field); rows.append(row) }
    guard !rows.isEmpty else { return nil }
    let body = rows.map { "<tr>" + $0.map { "<td>\(esc($0))</td>" }.joined() + "</tr>" }.joined()
    return """
    <!doctype html><meta charset="utf-8"><style>body{font:9pt -apple-system,Helvetica,sans-serif;margin:0;color:#000}\
    table{border-collapse:collapse}td{border:0.5pt solid #999;padding:2pt 4pt;vertical-align:top}\
    tr:first-child td{font-weight:600}</style><table>\(body)</table>
    """
  }

  // MARK: Done

  private func finish(_ outcome: Result<Int, Failure>) {
    guard let done = completion else { return }
    completion = nil
    deadline?.invalidate()
    deadline = nil
    if let web = webView {
      web.stopLoading()
      web.navigationDelegate = nil
      web.removeFromSuperview()
    }
    webView = nil
    if case .failure = outcome {
      try? FileManager.default.removeItem(at: output)
      try? FileManager.default.removeItem(at: output.appendingPathExtension("part"))
    }
    done(outcome)
  }
}
// MARK: - Document conversion end

/// Slides PDF from a library video (lib/core/services/slides_pdf.dart). Pixel arithmetic only, on the phone: no AI,
/// no OCR, no server.
/// `extract({url, outDir, intervalSec, maxFrames, maxDurationSec})` → `{slides: [{path, timeSec}], scanned,
///   durationSec, scannedSec, cancelled, truncatedByLength, truncatedByCount, motionRatio, error?}`.
///   `url` is a signed https URL (AVURLAsset streams only the byte ranges it needs) or an absolute file path.
///   Kept frames are JPEGs in `outDir` (slide_001.jpg …).
/// While it runs, the channel calls Dart's `progress({scanned, total, found, timeSec, durationSec})`.
/// `cancel` stops the running extraction; `extract` then answers with `cancelled: true`.
enum SlidesChannel {
  private static var running: SlidesExtractor?

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "plix/slides", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "extract":
        guard let args = call.arguments as? [String: Any],
              let raw = args["url"] as? String, !raw.isEmpty,
              let outDir = args["outDir"] as? String,
              let url = raw.hasPrefix("/") ? URL(fileURLWithPath: raw) : URL(string: raw)
        else {
          result(FlutterError(code: "bad_args", message: "extract needs url and outDir", details: nil))
          return
        }
        guard running == nil else {
          result(FlutterError(code: "busy", message: "A slides PDF is already being made", details: nil))
          return
        }
        var options = SlidesExtractor.Options()
        if let v = (args["intervalSec"] as? NSNumber)?.doubleValue, v > 0 { options.interval = v }
        if let v = (args["maxFrames"] as? NSNumber)?.intValue, v > 0 { options.maxSlides = v }
        if let v = (args["maxDurationSec"] as? NSNumber)?.doubleValue, v > 0 { options.maxDuration = v }
        let extractor = SlidesExtractor(url: url, outDir: URL(fileURLWithPath: outDir), options: options)
        running = extractor
        extractor.run(
          progress: { p in
            DispatchQueue.main.async { channel.invokeMethod("progress", arguments: p.dictionary) }
          },
          completion: { outcome in
            DispatchQueue.main.async {
              if running === extractor { running = nil }
              result(outcome.dictionary)
            }
          })
      case "cancel":
        running?.cancel()
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

// MARK: - Slides extraction begin (no UIKit or Flutter in here: it also builds on macOS for the desktop check)

/// Decides which sampled frames are slides. Each sample is a small greyscale thumbnail (64×36, 0–255).
/// A frame is a new slide when it differs from the last KEPT slide (mean absolute difference, or the share of pixels
/// that moved a lot, which catches a changed title on the same template) AND the next sample matches it (so a
/// cross-fade, a build animation or a hand passing in front is skipped). Near-uniform frames (black, white, a fade)
/// are never slides. `motionRatio` (samples that didn't hold still / all) tells a talking head from a slide deck.
struct SlideChangeDetector {
  struct Thresholds {
    var changeMAD = 8.0         // mean |Δ| over the thumbnail, 0–255
    var changeFraction = 0.05   // or ≥ 5 % of pixels moved by ≥ bigDelta
    var stableMAD = 4.0         // "held still" between two samples
    var stableFraction = 0.03
    var bigDelta = 28
    var blankStdDev = 6.0       // below this the frame is near-uniform
    var duplicateMAD = 10.0     // vs ANY kept slide: closer than this is the same page again (lighting/camera shift)
  }

  enum Decision: Equatable {
    case none
    /// This sample may be a new slide; keep its image until the next sample says.
    case candidate
    /// The candidate held still: this sample's image is the slide, first seen at `since`.
    case keep(since: Double)
  }

  let thresholds: Thresholds
  private var lastKept: [UInt8]?
  private var keptAll: [[UInt8]] = []
  private var pending: (thumb: [UInt8], time: Double)?
  private var previous: [UInt8]?
  private(set) var samples = 0
  private(set) var moving = 0

  init(thresholds: Thresholds = Thresholds()) { self.thresholds = thresholds }

  var motionRatio: Double { samples == 0 ? 0 : Double(moving) / Double(samples) }

  static func difference(_ a: [UInt8], _ b: [UInt8], bigDelta: Int) -> (mad: Double, fraction: Double) {
    guard a.count == b.count, !a.isEmpty else { return (255, 1) }
    var sum = 0
    var big = 0
    for i in 0..<a.count {
      let d = abs(Int(a[i]) - Int(b[i]))
      sum += d
      if d >= bigDelta { big += 1 }
    }
    return (Double(sum) / Double(a.count), Double(big) / Double(a.count))
  }

  static func stdDev(_ a: [UInt8]) -> Double {
    guard !a.isEmpty else { return 0 }
    let mean = Double(a.reduce(0) { $0 + Int($1) }) / Double(a.count)
    let v = a.reduce(0.0) { $0 + (Double($1) - mean) * (Double($1) - mean) } / Double(a.count)
    return v.squareRoot()
  }

  private func changed(_ a: [UInt8], _ b: [UInt8]) -> Bool {
    let d = Self.difference(a, b, bigDelta: thresholds.bigDelta)
    return d.mad >= thresholds.changeMAD || d.fraction >= thresholds.changeFraction
  }

  private func isDuplicate(_ t: [UInt8]) -> Bool {
    keptAll.contains { Self.difference($0, t, bigDelta: thresholds.bigDelta).mad < thresholds.duplicateMAD }
  }

  private func stable(_ a: [UInt8], _ b: [UInt8]) -> Bool {
    let d = Self.difference(a, b, bigDelta: thresholds.bigDelta)
    return d.mad < thresholds.stableMAD && d.fraction < thresholds.stableFraction
  }

  mutating func feed(_ thumb: [UInt8], at time: Double) -> Decision {
    if let prev = previous {
      samples += 1
      if !stable(prev, thumb) { moving += 1 }
    }
    previous = thumb
    if Self.stdDev(thumb) < thresholds.blankStdDev {
      pending = nil
      return .none
    }
    if let p = pending {
      if stable(p.thumb, thumb) {
        pending = nil
        // a page already kept earlier (same page shown again, or the camera nudged): not a new slide (Mikky, 2026-12-01)
        if isDuplicate(thumb) { lastKept = thumb; return .none }
        lastKept = thumb
        keptAll.append(thumb)
        return .keep(since: p.time)
      }
      // still moving: this sample is the new candidate, unless it went back to the last slide
      if let kept = lastKept, !changed(kept, thumb) {
        pending = nil
        return .none
      }
      pending = (thumb, time)
      return .candidate
    }
    if let kept = lastKept, !changed(kept, thumb) { return .none }
    pending = (thumb, time)
    return .candidate
  }

  /// End of the video: a candidate seen on the very last sample has nothing left to contradict it, so it counts.
  mutating func finish() -> Double? {
    defer { pending = nil }
    return pending?.time
  }
}

final class SlidesExtractor {
  struct Options {
    var interval = 2.0              // seconds between samples
    var maxSlides = 300             // DocLimits.maxPages
    var maxDuration = 3 * 3600.0    // only the first 3 hours are scanned
    var maxSize = 1600.0            // long side of a kept slide, px
    var tolerance = 0.5             // AVAssetImageGenerator time tolerance either side, s
    var jpegQuality = 0.85
    var thresholds = SlideChangeDetector.Thresholds()
  }

  struct Progress {
    let scanned: Int
    let total: Int
    let found: Int
    let time: Double
    let duration: Double
    var dictionary: [String: Any] {
      ["scanned": scanned, "total": total, "found": found, "timeSec": time, "durationSec": duration]
    }
  }

  struct Outcome {
    var slides: [(path: String, time: Double)] = []
    var scanned = 0
    var duration = 0.0
    var scannedUpTo = 0.0
    var cancelled = false
    var truncatedByLength = false
    var truncatedByCount = false
    var motionRatio = 0.0
    var error: String?
    var dictionary: [String: Any] {
      var d: [String: Any] = [
        "slides": slides.map { ["path": $0.path, "timeSec": $0.time] as [String: Any] },
        "scanned": scanned,
        "durationSec": duration,
        "scannedSec": scannedUpTo,
        "cancelled": cancelled,
        "truncatedByLength": truncatedByLength,
        "truncatedByCount": truncatedByCount,
        "motionRatio": motionRatio,
      ]
      if let error = error { d["error"] = error }
      return d
    }
  }

  static let thumbWidth = 64
  static let thumbHeight = 36

  private let url: URL
  private let outDir: URL
  private let options: Options
  private let queue = DispatchQueue(label: "app.useplix.slides", qos: .userInitiated)
  private let lock = NSLock()
  private var _cancelled = false
  private var isCancelled: Bool {
    lock.lock()
    defer { lock.unlock() }
    return _cancelled
  }

  init(url: URL, outDir: URL, options: Options = Options()) {
    self.url = url
    self.outDir = outDir
    self.options = options
  }

  func cancel() {
    lock.lock()
    _cancelled = true
    lock.unlock()
  }

  func run(progress: @escaping (Progress) -> Void, completion: @escaping (Outcome) -> Void) {
    queue.async { completion(self.extract(progress: progress)) }
  }

  /// Blocks the calling (background) thread until done.
  func extract(progress: (Progress) -> Void) -> Outcome {
    var out = Outcome()
    let asset = AVURLAsset(url: url)
    guard let loaded = Self.load(asset) else {
      out.error = "unreadable"
      return out
    }
    let (duration, hasVideo) = loaded
    guard hasVideo, duration.isFinite, duration > 0 else {
      out.error = "noVideo"
      return out
    }
    out.duration = duration
    let end = min(duration, options.maxDuration)
    out.truncatedByLength = duration > options.maxDuration

    try? FileManager.default.createDirectory(at: outDir, withIntermediateDirectories: true)
    let generator = AVAssetImageGenerator(asset: asset)
    generator.appliesPreferredTrackTransform = true
    let tol = CMTime(seconds: options.tolerance, preferredTimescale: 600)
    generator.requestedTimeToleranceBefore = tol
    generator.requestedTimeToleranceAfter = tol
    generator.maximumSize = CGSize(width: options.maxSize, height: options.maxSize)

    var times: [Double] = []
    var t = 0.0
    while t < end {
      times.append(t)
      t += options.interval
    }
    // the last moments of the video too (a closing slide shown briefly)
    if let last = times.last, end - last > options.interval / 2 { times.append(max(0, end - 0.25)) }

    var detector = SlideChangeDetector(thresholds: options.thresholds)
    var pendingImage: CGImage?
    var failures = 0
    var lastReport = Date.distantPast

    func save(_ image: CGImage, time: Double) {
      let n = out.slides.count + 1
      let file = outDir.appendingPathComponent(String(format: "slide_%03d.jpg", n))
      if Self.writeJpeg(image, to: file, quality: options.jpegQuality) {
        out.slides.append((file.path, time))
      }
    }

    for (i, time) in times.enumerated() {
      if isCancelled {
        out.cancelled = true
        break
      }
      guard let image = Self.frame(generator, at: time) else {
        failures += 1
        // a run of misses means the stream is gone (offline, URL expired), not one bad frame
        if failures >= 5 || (out.scanned == 0 && failures >= 3) {
          out.error = out.scanned == 0 ? "unreadable" : "stopped"
          break
        }
        continue
      }
      failures = 0
      out.scanned += 1
      out.scannedUpTo = time
      let thumb = Self.thumbnail(image)
      switch detector.feed(thumb, at: time) {
      case .none:
        break
      case .candidate:
        pendingImage = image
      case .keep(let since):
        save(image, time: since)
        pendingImage = nil
      }
      let now = Date()
      if now.timeIntervalSince(lastReport) > 0.2 || i == times.count - 1 {
        lastReport = now
        progress(Progress(scanned: i + 1, total: times.count, found: out.slides.count, time: time, duration: end))
      }
      if out.slides.count >= options.maxSlides {
        out.truncatedByCount = i < times.count - 1
        break
      }
    }
    if !out.cancelled, out.error == nil, out.slides.count < options.maxSlides,
       let since = detector.finish(), let image = pendingImage {
      save(image, time: since)
    }
    out.motionRatio = detector.motionRatio
    return out
  }

  private final class Box<T> { var value: T?; init() {} }

  /// Duration (s) and whether there's a video track; nil when the asset can't be read at all.
  private static func load(_ asset: AVURLAsset) -> (Double, Bool)? {
    let done = DispatchSemaphore(value: 0)
    let answer = Box<(Double, Bool)>()
    Task {
      do {
        let duration = try await asset.load(.duration)
        let tracks = try await asset.loadTracks(withMediaType: .video)
        answer.value = (duration.seconds, !tracks.isEmpty)
      } catch {
        answer.value = nil
      }
      done.signal()
    }
    done.wait()
    return answer.value
  }

  private static func frame(_ generator: AVAssetImageGenerator, at seconds: Double) -> CGImage? {
    let time = CMTime(seconds: seconds, preferredTimescale: 600)
    if #available(iOS 16, macOS 13, *) {
      let done = DispatchSemaphore(value: 0)
      let image = Box<CGImage>()
      generator.generateCGImageAsynchronously(for: time) { cg, _, _ in
        image.value = cg
        done.signal()
      }
      done.wait()
      return image.value
    } else {
      return try? generator.copyCGImage(at: time, actualTime: nil)
    }
  }

  /// 64×36 greyscale, the frame squeezed to fit (aspect doesn't matter for comparing frames of one video).
  static func thumbnail(_ image: CGImage) -> [UInt8] {
    let w = thumbWidth, h = thumbHeight
    var px = [UInt8](repeating: 0, count: w * h)
    px.withUnsafeMutableBytes { buf in
      guard let ctx = CGContext(
        data: buf.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w,
        space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
      else { return }
      ctx.interpolationQuality = .medium
      ctx.draw(image, in: CGRect(x: 0, y: 0, width: w, height: h))
    }
    return px
  }

  static func writeJpeg(_ image: CGImage, to url: URL, quality: Double) -> Bool {
    guard let dest = CGImageDestinationCreateWithURL(url as CFURL, "public.jpeg" as CFString, 1, nil) else { return false }
    CGImageDestinationAddImage(dest, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
    return CGImageDestinationFinalize(dest)
  }
}
// MARK: - Slides extraction end

/// Earned app icons (S62). Names are the alternate icon sets in Assets.xcassets
/// (AppIcon-Peek …), listed in ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES.
/// `set(name|null)` → nil on success or an error string; `current` → name or nil;
/// `supported` → Bool.
enum AppIconChannel {
  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "plix/app_icon", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      DispatchQueue.main.async {
        let app = UIApplication.shared
        switch call.method {
        case "supported":
          result(app.supportsAlternateIcons)
        case "current":
          result(app.alternateIconName)
        case "set":
          let name = call.arguments as? String
          guard app.supportsAlternateIcons else {
            result("Alternate icons aren't supported on this device.")
            return
          }
          if app.alternateIconName == name {
            result(nil)
            return
          }
          app.setAlternateIconName(name) { error in
            DispatchQueue.main.async { result(error?.localizedDescription) }
          }
        default:
          result(FlutterMethodNotImplemented)
        }
      }
    }
  }
}

/// S30 smart paste: is there probably a web link on the clipboard, without reading it?
/// `hasProbableUrl` → `{"url": Bool, "changeCount": Int}`. `detectPatterns` only reports which patterns match, so iOS
/// shows no "pasted from" banner; the app reads the clipboard (Clipboard.getData) only when the person taps the card.
/// `changeCount` lets the app remember a dismissal until something new is copied.
enum ClipboardChannel {
  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "plix/clipboard", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      guard call.method == "hasProbableUrl" else {
        result(FlutterMethodNotImplemented)
        return
      }
      let board = UIPasteboard.general
      let count = board.changeCount
      // Nothing that could be a link: answer without asking the pasteboard anything more.
      guard board.hasURLs || board.hasStrings else {
        result(["url": false, "changeCount": count])
        return
      }
      let web = \UIPasteboard.DetectedValues.probableWebURL
      board.detectPatterns(for: [web]) { outcome in
        let found: Bool
        switch outcome {
        case .success(let patterns): found = patterns.contains(web)
        case .failure: found = false
        }
        DispatchQueue.main.async { result(["url": found, "changeCount": count]) }
      }
    }
  }
}

/// Word, PowerPoint, Excel and image resources (the live library is mixed, not all PDF).
/// `thumbnail({path, w, h})` → PNG bytes of the first page/slide at w×h pixels, or nil.
/// `open(path)` → shows the file full screen in QLPreviewController (native Word/PowerPoint
/// rendering, slides page by page); answers true when the reader closes it, false if it can't.
/// The path must carry the real extension (.docx, .pptx …): QuickLook picks its renderer by it.
/// `playUrl(urlOrPath)` → plays a library video full screen in AVPlayerViewController (native controls, AirPlay,
/// picture in picture off). An https URL streams (no download first); an absolute path plays from disk. Answers true
/// when the player closes, false if the video couldn't be loaded.
enum QuickLookChannel {
  private static var presented: QuickLookPresenter?

  static func register(messenger: FlutterBinaryMessenger) {
    let channel = FlutterMethodChannel(name: "plix/quicklook", binaryMessenger: messenger)
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "thumbnail":
        guard let args = call.arguments as? [String: Any], let path = args["path"] as? String else {
          result(nil)
          return
        }
        let w = (args["w"] as? NSNumber)?.doubleValue ?? 600
        let h = (args["h"] as? NSNumber)?.doubleValue ?? 848
        let request = QLThumbnailGenerator.Request(
          fileAt: URL(fileURLWithPath: path),
          size: CGSize(width: w, height: h),
          scale: 1,
          representationTypes: .thumbnail)
        QLThumbnailGenerator.shared.generateBestRepresentation(for: request) { rep, _ in
          let png = rep?.uiImage.pngData()
          DispatchQueue.main.async {
            result(png.map { FlutterStandardTypedData(bytes: $0) })
          }
        }
      case "open":
        DispatchQueue.main.async {
          guard let path = call.arguments as? String else {
            result(false)
            return
          }
          let url = URL(fileURLWithPath: path) as NSURL
          guard QLPreviewController.canPreview(url), let top = topController() else {
            result(false)
            return
          }
          let presenter = QuickLookPresenter(url: url as URL) {
            presented = nil
            result(true)
          }
          presented = presenter
          let controller = QLPreviewController()
          controller.dataSource = presenter
          controller.delegate = presenter
          controller.modalPresentationStyle = .fullScreen
          top.present(controller, animated: true)
        }
      case "playUrl":
        DispatchQueue.main.async {
          guard let raw = call.arguments as? String, !raw.isEmpty, let top = topController() else {
            result(false)
            return
          }
          // An absolute path plays from disk; anything else is a (signed) URL and streams.
          let url = raw.hasPrefix("/") ? URL(fileURLWithPath: raw) : URL(string: raw)
          guard let url else {
            result(false)
            return
          }
          VideoPresenter.present(url: url, from: top) { played in result(played) }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private static func topController() -> UIViewController? {
    let window = UIApplication.shared.connectedScenes
      .compactMap { $0 as? UIWindowScene }
      .flatMap { $0.windows }
      .first { $0.isKeyWindow }
    var top = window?.rootViewController
    while let next = top?.presentedViewController { top = next }
    return top
  }
}

final class QuickLookPresenter: NSObject, QLPreviewControllerDataSource, QLPreviewControllerDelegate {
  private let url: URL
  private var done: (() -> Void)?

  init(url: URL, done: @escaping () -> Void) {
    self.url = url
    self.done = done
  }

  func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }

  func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
    url as NSURL
  }

  // Read-only: no markup or edits on a shared resource.
  func previewController(_ controller: QLPreviewController, editingModeFor previewItem: QLPreviewItem) -> QLPreviewItemEditingMode {
    .disabled
  }

  func previewControllerDidDismiss(_ controller: QLPreviewController) {
    done?()
    done = nil
  }
}

/// One full-screen video at a time. Plays through the silent switch (a lecture is the point of opening it); answers
/// once: true when the person closes it, false (and closes itself) if the item fails to load.
final class VideoPresenter: AVPlayerViewController {
  private static var current: VideoPresenter?
  private var done: ((Bool) -> Void)?
  private var status: NSKeyValueObservation?

  static func present(url: URL, from top: UIViewController, done: @escaping (Bool) -> Void) {
    try? AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback)
    let item = AVPlayerItem(url: url)
    let controller = VideoPresenter()
    controller.done = done
    controller.player = AVPlayer(playerItem: item)
    controller.allowsPictureInPicturePlayback = false
    controller.modalPresentationStyle = .fullScreen
    controller.status = item.observe(\.status, options: [.new]) { [weak controller] item, _ in
      guard item.status == .failed else { return }
      DispatchQueue.main.async {
        guard let controller else { return }
        controller.finish(false)
        controller.dismiss(animated: true)
      }
    }
    current = controller
    top.present(controller, animated: true) { controller.player?.play() }
  }

  override func viewDidDisappear(_ animated: Bool) {
    super.viewDidDisappear(animated)
    guard isBeingDismissed || presentingViewController == nil else { return }
    player?.pause()
    finish(true)
  }

  private func finish(_ played: Bool) {
    status?.invalidate()
    status = nil
    done?(played)
    done = nil
    if VideoPresenter.current === self { VideoPresenter.current = nil }
  }
}
