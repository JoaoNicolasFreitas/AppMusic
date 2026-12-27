import AVFoundation
import Flutter
import UIKit
import WebKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var libraryStore: IosMediaLibraryStore?
  private var downloadImporter: IosDownloadImporter?
  private var jsChallengeBridge: IosJsChallengeBridge?
  private var downloadEventsHandler: NoopDownloadEventsHandler?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    registerNativeChannels(messenger: engineBridge.applicationRegistrar.messenger())
  }

  private func registerNativeChannels(messenger: FlutterBinaryMessenger) {
    let store = IosMediaLibraryStore()
    let importer = IosDownloadImporter(store: store)
    let jsBridge = IosJsChallengeBridge()
    let eventsHandler = NoopDownloadEventsHandler()

    libraryStore = store
    downloadImporter = importer
    jsChallengeBridge = jsBridge
    downloadEventsHandler = eventsHandler

    let libraryChannel = FlutterMethodChannel(
      name: "appmusic/media_library",
      binaryMessenger: messenger
    )
    libraryChannel.setMethodCallHandler { [weak store] call, result in
      guard let store = store else {
        result(FlutterError(code: "unavailable", message: "Biblioteca indisponível.", details: nil))
        return
      }
      switch call.method {
      case "querySongs":
        DispatchQueue.global(qos: .userInitiated).async {
          do {
            let songs = try store.querySongs()
            DispatchQueue.main.async { result(songs) }
          } catch {
            DispatchQueue.main.async {
              result(FlutterError(code: "media_query_failed", message: error.localizedDescription, details: nil))
            }
          }
        }
      case "getArtwork":
        guard let args = call.arguments as? [String: Any],
              let idNum = args["id"] as? NSNumber else {
          result(FlutterError(code: "invalid_id", message: "Identificador de mídia inválido.", details: nil))
          return
        }
        let mediaId = idNum.intValue
        DispatchQueue.global(qos: .userInitiated).async {
          let bytes = store.queryArtwork(mediaId: mediaId)
          DispatchQueue.main.async {
            if let bytes = bytes {
              result(FlutterStandardTypedData(bytes: bytes))
            } else {
              result(nil)
            }
          }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    let deletionChannel = FlutterMethodChannel(
      name: "appmusic/media_deletion",
      binaryMessenger: messenger
    )
    deletionChannel.setMethodCallHandler { [weak store] call, result in
      guard call.method == "deleteAudio" else {
        result(FlutterMethodNotImplemented)
        return
      }
      guard let store = store else {
        result(FlutterError(code: "unavailable", message: "Biblioteca indisponível.", details: nil))
        return
      }
      guard let args = call.arguments as? [String: Any],
            let idNum = args["id"] as? NSNumber else {
        result(FlutterError(code: "invalid_id", message: "Identificador de mídia inválido.", details: nil))
        return
      }
      let mediaId = idNum.intValue
      DispatchQueue.global(qos: .userInitiated).async {
        do {
          let deleted = try store.deleteAudio(mediaId: mediaId)
          DispatchQueue.main.async { result(deleted) }
        } catch {
          DispatchQueue.main.async {
            result(FlutterError(code: "delete_failed", message: error.localizedDescription, details: nil))
          }
        }
      }
    }

    let downloaderChannel = FlutterMethodChannel(
      name: "appmusic/media_downloader",
      binaryMessenger: messenger
    )
    downloaderChannel.setMethodCallHandler { [weak importer] call, result in
      guard let importer = importer else {
        result(FlutterError(code: "unavailable", message: "Importador indisponível.", details: nil))
        return
      }
      switch call.method {
      case "importDownloadedAudio":
        let args = call.arguments as? [String: Any] ?? [:]
        importer.importDownloadedAudio(
          filePath: args["filePath"] as? String,
          title: args["title"] as? String,
          artist: args["artist"] as? String,
          album: args["album"] as? String,
          fileExtension: args["extension"] as? String,
          artworkPath: args["artworkPath"] as? String,
          result: result
        )
      case "cancelDownload", "restoreDownloads":
        result(nil)
      default:
        result(FlutterMethodNotImplemented)
      }
    }

    let eventsChannel = FlutterEventChannel(
      name: "appmusic/media_downloader/events",
      binaryMessenger: messenger
    )
    eventsChannel.setStreamHandler(eventsHandler)

    let jsSolverChannel = FlutterMethodChannel(
      name: "appmusic/js_solver",
      binaryMessenger: messenger
    )
    jsSolverChannel.setMethodCallHandler { [weak jsBridge] call, result in
      guard let jsBridge = jsBridge else {
        result(FlutterError(code: "webview_unavailable", message: "Solver JS indisponível.", details: nil))
        return
      }
      jsBridge.handle(call: call, result: result)
    }
  }
}

private final class NoopDownloadEventsHandler: NSObject, FlutterStreamHandler {
  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    return nil
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    return nil
  }
}

// MARK: - Biblioteca local iOS (Documents/AppMusic + índice estável)

private struct IosCatalogEntry: Codable {
  let id: Int
  var fileName: String
  var title: String
  var artist: String
  var album: String
  var durationMs: Int
  var dateAdded: Int
}

private struct IosCatalogFile: Codable {
  var nextId: Int
  var entries: [IosCatalogEntry]
}

private final class IosMediaLibraryStore {
  private let queue = DispatchQueue(label: "com.example.appmusic.iosLibraryStore")
  private let fm = FileManager.default
  private static let supportedExtensions: Set<String> = [
    "mp3", "m4a", "mp4", "aac", "ogg", "opus", "wav", "flac", "webm"
  ]

  var musicDirectory: URL {
    let docs = fm.urls(for: .documentDirectory, in: .userDomainMask)[0]
    let dir = docs.appendingPathComponent("AppMusic", isDirectory: true)
    if !fm.fileExists(atPath: dir.path) {
      try? fm.createDirectory(at: dir, withIntermediateDirectories: true)
    }
    return dir
  }

  private var supportDirectory: URL {
    let support = fm.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
    if !fm.fileExists(atPath: support.path) {
      try? fm.createDirectory(at: support, withIntermediateDirectories: true)
    }
    return support
  }

  private var catalogUrl: URL {
    supportDirectory.appendingPathComponent("appmusic_ios_catalog.json")
  }

  func artworkCacheUrl(mediaId: Int) -> URL {
    supportDirectory.appendingPathComponent("artwork_\(mediaId).jpg")
  }

  func querySongs() throws -> [[String: Any]] {
    return try queue.sync {
      var catalog = loadCatalogLocked()
      let dir = musicDirectory
      let diskUrls = (try? fm.contentsOfDirectory(
        at: dir,
        includingPropertiesForKeys: [.isRegularFileKey, .creationDateKey, .contentModificationDateKey],
        options: [.skipsHiddenFiles]
      )) ?? []

      var diskFilesByName: [String: URL] = [:]
      for url in diskUrls {
        let ext = url.pathExtension.lowercased()
        guard Self.supportedExtensions.contains(ext) else { continue }
        let name = url.lastPathComponent
        if name.uppercased().hasPrefix("AUD-") { continue }
        diskFilesByName[name] = url
      }

      var changed = false

      // Remove entradas cujos arquivos foram apagados pelo usuário no app Arquivos.
      let beforeCount = catalog.entries.count
      catalog.entries.removeAll { diskFilesByName[$0.fileName] == nil }
      if catalog.entries.count != beforeCount {
        changed = true
      }

      // Descobre arquivos novos adicionados manualmente pelo usuário em Arquivos -> MusicPlay.
      let knownNames = Set(catalog.entries.map { $0.fileName })
      for (name, url) in diskFilesByName where !knownNames.contains(name) {
        let meta = inspectAudioFile(url: url)
        let id = catalog.nextId
        catalog.nextId += 1
        let fallbackTitle = url.deletingPathExtension().lastPathComponent
        let entry = IosCatalogEntry(
          id: id,
          fileName: name,
          title: meta.title ?? (fallbackTitle.isEmpty ? "Faixa sem título" : fallbackTitle),
          artist: meta.artist ?? "Artista desconhecido",
          album: meta.album ?? "Álbum desconhecido",
          durationMs: meta.durationMs,
          dateAdded: meta.dateAdded
        )
        catalog.entries.append(entry)
        changed = true
      }

      if changed {
        saveCatalogLocked(catalog)
      }

      let sorted = catalog.entries.sorted {
        $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending
      }

      return sorted.map { entry in
        let fileUrl = dir.appendingPathComponent(entry.fileName)
        let artUrl = artworkCacheUrl(mediaId: entry.id)
        var map: [String: Any] = [
          "id": entry.id,
          "uri": fileUrl.absoluteString,
          "title": entry.title,
          "artist": entry.artist,
          "album": entry.album,
          "duration": entry.durationMs,
          "dateAdded": entry.dateAdded,
          "displayName": entry.fileName
        ]
        if fm.fileExists(atPath: artUrl.path),
           let attrs = try? fm.attributesOfItem(atPath: artUrl.path),
           let size = attrs[.size] as? NSNumber,
           size.intValue > 0 {
          map["artworkUri"] = artUrl.absoluteString
        }
        return map
      }
    }
  }

  func registerImportedTrack(
    fileUrl: URL,
    title: String,
    artist: String,
    album: String,
    artworkSourcePath: String?
  ) -> Int {
    return queue.sync {
      var catalog = loadCatalogLocked()
      let id = catalog.nextId
      catalog.nextId += 1

      let meta = inspectAudioFile(url: fileUrl)
      let entry = IosCatalogEntry(
        id: id,
        fileName: fileUrl.lastPathComponent,
        title: title,
        artist: artist,
        album: album,
        durationMs: meta.durationMs,
        dateAdded: Int(Date().timeIntervalSince1970)
      )
      catalog.entries.append(entry)
      saveCatalogLocked(catalog)

      if let artPath = artworkSourcePath, !artPath.isEmpty {
        let srcUrl = URL(fileURLWithPath: artPath)
        if fm.fileExists(atPath: srcUrl.path),
           let data = try? Data(contentsOf: srcUrl),
           !data.isEmpty {
          let dstUrl = artworkCacheUrl(mediaId: id)
          try? data.write(to: dstUrl, options: .atomic)
          try? fm.removeItem(at: srcUrl)
        }
      }

      return id
    }
  }

  func queryArtwork(mediaId: Int) -> Data? {
    let cachedUrl = artworkCacheUrl(mediaId: mediaId)
    if fm.fileExists(atPath: cachedUrl.path),
       let data = try? Data(contentsOf: cachedUrl),
       !data.isEmpty {
      return data
    }

    let fileUrl: URL? = queue.sync {
      let catalog = loadCatalogLocked()
      guard let entry = catalog.entries.first(where: { $0.id == mediaId }) else {
        return nil
      }
      return musicDirectory.appendingPathComponent(entry.fileName)
    }

    guard let audioUrl = fileUrl, fm.fileExists(atPath: audioUrl.path) else {
      return nil
    }

    let asset = AVURLAsset(url: audioUrl)
    for item in asset.commonMetadata where item.commonKey == .commonKeyArtwork {
      if let data = item.dataValue, !data.isEmpty {
        return data
      }
    }
    return nil
  }

  func deleteAudio(mediaId: Int) throws -> Bool {
    return try queue.sync {
      var catalog = loadCatalogLocked()
      guard let index = catalog.entries.firstIndex(where: { $0.id == mediaId }) else {
        return false
      }
      let entry = catalog.entries.remove(at: index)
      let fileUrl = musicDirectory.appendingPathComponent(entry.fileName)
      if fm.fileExists(atPath: fileUrl.path) {
        try fm.removeItem(at: fileUrl)
      }
      let artUrl = artworkCacheUrl(mediaId: mediaId)
      if fm.fileExists(atPath: artUrl.path) {
        try? fm.removeItem(at: artUrl)
      }
      saveCatalogLocked(catalog)
      return true
    }
  }

  func uniqueDestinationUrl(baseName: String, ext: String) -> URL {
    let dir = musicDirectory
    var candidate = dir.appendingPathComponent("\(baseName).\(ext)")
    var counter = 2
    while fm.fileExists(atPath: candidate.path) {
      candidate = dir.appendingPathComponent("\(baseName) (\(counter)).\(ext)")
      counter += 1
    }
    return candidate
  }

  private func loadCatalogLocked() -> IosCatalogFile {
    guard fm.fileExists(atPath: catalogUrl.path),
          let data = try? Data(contentsOf: catalogUrl),
          let decoded = try? JSONDecoder().decode(IosCatalogFile.self, from: data) else {
      return IosCatalogFile(nextId: 1, entries: [])
    }
    return decoded
  }

  private func saveCatalogLocked(_ catalog: IosCatalogFile) {
    if let data = try? JSONEncoder().encode(catalog) {
      try? data.write(to: catalogUrl, options: .atomic)
    }
  }

  private func inspectAudioFile(url: URL) -> (
    title: String?,
    artist: String?,
    album: String?,
    durationMs: Int,
    dateAdded: Int
  ) {
    let asset = AVURLAsset(url: url)
    let seconds = CMTimeGetSeconds(asset.duration)
    let durationMs = (seconds.isFinite && seconds > 0) ? Int(seconds * 1000.0) : 0

    var title: String?
    var artist: String?
    var album: String?
    for item in asset.commonMetadata {
      guard let key = item.commonKey,
            let value = item.stringValue?.trimmingCharacters(in: .whitespacesAndNewlines),
            !value.isEmpty else { continue }
      switch key {
      case .commonKeyTitle:
        title = title ?? value
      case .commonKeyArtist:
        artist = artist ?? value
      case .commonKeyAlbumName:
        album = album ?? value
      default:
        break
      }
    }

    let values = try? url.resourceValues(forKeys: [.creationDateKey, .contentModificationDateKey])
    let date = values?.contentModificationDate ?? values?.creationDate ?? Date()
    return (title, artist, album, durationMs, Int(date.timeIntervalSince1970))
  }
}

// MARK: - Importador de downloads iOS (extração AAC via AVAssetExportSession)

private final class IosDownloadImporter {
  private let store: IosMediaLibraryStore
  private let importQueue = DispatchQueue(label: "com.example.appmusic.iosImport", qos: .userInitiated)
  private let fm = FileManager.default
  private static let allowedExtensions: Set<String> = [
    "mp3", "m4a", "mp4", "aac", "ogg", "opus", "wav", "flac", "webm"
  ]

  init(store: IosMediaLibraryStore) {
    self.store = store
  }

  func importDownloadedAudio(
    filePath: String?,
    title: String?,
    artist: String?,
    album: String?,
    fileExtension: String?,
    artworkPath: String?,
    result: @escaping FlutterResult
  ) {
    guard let filePath = filePath, !filePath.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
      result(FlutterError(code: "invalid_path", message: "Caminho do arquivo baixado é inválido.", details: nil))
      return
    }
    let sourceUrl = URL(fileURLWithPath: filePath)
    guard fm.fileExists(atPath: sourceUrl.path) else {
      result(FlutterError(code: "file_not_found", message: "Arquivo temporário não encontrado.", details: nil))
      return
    }

    importQueue.async { [weak self] in
      guard let self = self else { return }
      do {
        let trackTitle = (title ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let finalTitle = trackTitle.isEmpty ? "Música baixada" : trackTitle
        let trackArtist = (artist ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let finalArtist = trackArtist.isEmpty ? "Artista desconhecido" : trackArtist
        let trackAlbum = (album ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        let finalAlbum = trackAlbum.isEmpty ? "Downloads" : trackAlbum

        var effectiveExt = (fileExtension ?? sourceUrl.pathExtension)
          .lowercased()
          .trimmingCharacters(in: CharacterSet(charactersIn: ". "))
        if !Self.allowedExtensions.contains(effectiveExt) {
          effectiveExt = "mp3"
        }

        var fileToImport = sourceUrl
        var extractedTempUrl: URL?

        // RN-40: Se o destino é áudio e o container tem trilha de vídeo (MP4 do YouTube),
        // extrai somente o áudio AAC nativamente para .m4a.
        let isAudioTarget = effectiveExt == "m4a" || effectiveExt == "aac" || effectiveExt == "mp3"
        if isAudioTarget && self.hasVideoTrack(url: sourceUrl) {
          let tempOut = sourceUrl.deletingLastPathComponent()
            .appendingPathComponent("extracted_\(UUID().uuidString).m4a")
          if self.extractAudioToM4a(sourceUrl: sourceUrl, outputUrl: tempOut) {
            fileToImport = tempOut
            extractedTempUrl = tempOut
            effectiveExt = "m4a"
          }
        }

        let safeBase = self.safeBaseName(finalTitle)
        let destinationUrl = self.store.uniqueDestinationUrl(baseName: safeBase, ext: effectiveExt)
        try self.fm.copyItem(at: fileToImport, to: destinationUrl)

        if let extractedTempUrl = extractedTempUrl {
          try? self.fm.removeItem(at: extractedTempUrl)
        }
        try? self.fm.removeItem(at: sourceUrl)

        let mediaId = self.store.registerImportedTrack(
          fileUrl: destinationUrl,
          title: finalTitle,
          artist: finalArtist,
          album: finalAlbum,
          artworkSourcePath: artworkPath
        )

        DispatchQueue.main.async {
          result([
            "mediaId": mediaId,
            "outputUri": destinationUrl.absoluteString
          ])
        }
      } catch {
        DispatchQueue.main.async {
          result(FlutterError(
            code: "import_failed",
            message: error.localizedDescription,
            details: nil
          ))
        }
      }
    }
  }

  private func hasVideoTrack(url: URL) -> Bool {
    let asset = AVURLAsset(url: url)
    return !asset.tracks(withMediaType: .video).isEmpty
  }

  private func extractAudioToM4a(sourceUrl: URL, outputUrl: URL) -> Bool {
    let asset = AVURLAsset(url: sourceUrl)
    guard !asset.tracks(withMediaType: .audio).isEmpty else { return false }

    if fm.fileExists(atPath: outputUrl.path) {
      try? fm.removeItem(at: outputUrl)
    }

    guard let exportSession = AVAssetExportSession(
      asset: asset,
      presetName: AVAssetExportPresetAppleM4A
    ) else {
      return false
    }

    exportSession.outputURL = outputUrl
    exportSession.outputFileType = .m4a
    exportSession.shouldOptimizeForNetworkUse = true

    let semaphore = DispatchSemaphore(value: 0)
    exportSession.exportAsynchronously {
      semaphore.signal()
    }
    _ = semaphore.wait(timeout: .now() + 60)

    if exportSession.status == .completed,
       fm.fileExists(atPath: outputUrl.path),
       let attrs = try? fm.attributesOfItem(atPath: outputUrl.path),
       let size = attrs[.size] as? NSNumber,
       size.intValue > 0 {
      return true
    }

    try? fm.removeItem(at: outputUrl)
    return false
  }

  private func safeBaseName(_ value: String) -> String {
    let allowed = CharacterSet.alphanumerics.union(CharacterSet(charactersIn: "._ -"))
    let replacedScalars = value.unicodeScalars.map {
      allowed.contains($0) ? Character($0) : Character("_")
    }
    let collapsed = String(replacedScalars)
      .replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
      .trimmingCharacters(in: .whitespacesAndNewlines)
    let fallback = collapsed.isEmpty ? "musica" : collapsed
    let limited = String(fallback.prefix(120))
    let url = URL(fileURLWithPath: limited)
    let existingExt = url.pathExtension.lowercased()
    if !existingExt.isEmpty && Self.allowedExtensions.contains(existingExt) {
      let stripped = url.deletingPathExtension().lastPathComponent
      return stripped.isEmpty ? "musica" : stripped
    }
    return limited
  }
}

// MARK: - Solver JS offline do YouTube no iOS (WKWebView + EJS 0.9.0)

private final class IosJsChallengeBridge: NSObject, WKNavigationDelegate {
  private var webView: WKWebView?
  private var pageReady = false
  private var pendingQueue: [PendingEval] = []

  private struct PendingEval {
    let playerUrl: String
    let playerScript: String?
    let libJs: String?
    let coreJs: String?
    let requests: [[String: Any]]
    let result: FlutterResult
  }

  func handle(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard call.method == "solveYouTubeChallenge" else {
      result(FlutterMethodNotImplemented)
      return
    }
    guard let args = call.arguments as? [String: Any],
          let playerUrl = args["playerUrl"] as? String,
          !playerUrl.isEmpty,
          let requests = args["requests"] as? [[String: Any]],
          !requests.isEmpty else {
      result(FlutterError(code: "invalid_args", message: "Parâmetros de desafio JS inválidos.", details: nil))
      return
    }

    let entry = PendingEval(
      playerUrl: playerUrl,
      playerScript: args["playerScript"] as? String,
      libJs: args["libJs"] as? String,
      coreJs: args["coreJs"] as? String,
      requests: requests,
      result: result
    )

    DispatchQueue.main.async { [weak self] in
      guard let self = self else { return }
      self.ensureWebView()
      self.pendingQueue.append(entry)
      if self.pageReady {
        self.drainQueue()
      }
    }
  }

  private func ensureWebView() {
    if webView != nil { return }
    let config = WKWebViewConfiguration()
    config.websiteDataStore = .nonPersistent()
    let wv = WKWebView(frame: .zero, configuration: config)
    wv.navigationDelegate = self
    webView = wv
    wv.loadHTMLString(
      "<!doctype html><html><head><meta charset=\"utf-8\"></head><body></body></html>",
      baseURL: nil
    )
  }

  func webView(
    _ webView: WKWebView,
    decidePolicyFor navigationAction: WKNavigationAction,
    decisionHandler: @escaping (WKNavigationActionPolicy) -> Void
  ) {
    // Permite apenas o documento inicial offline; bloqueia qualquer navegação externa.
    if navigationAction.request.url == nil ||
       navigationAction.request.url?.absoluteString == "about:blank" {
      decisionHandler(.allow)
    } else {
      decisionHandler(.cancel)
    }
  }

  func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
    pageReady = true
    drainQueue()
  }

  private func drainQueue() {
    guard let wv = webView else { return }
    while !pendingQueue.isEmpty {
      let entry = pendingQueue.removeFirst()
      execute(entry: entry, in: wv)
    }
  }

  private func execute(entry: PendingEval, in webView: WKWebView) {
    var settled = false
    let completeOnce: (Any?) -> Void = { value in
      DispatchQueue.main.async {
        guard !settled else { return }
        settled = true
        entry.result(value)
      }
    }

    DispatchQueue.main.asyncAfter(deadline: .now() + 20.0) {
      completeOnce(FlutterError(
        code: "js_timeout",
        message: "Tempo esgotado ao decifrar assinatura do YouTube.",
        details: nil
      ))
    }

    let scriptBody = """
      if (typeof structuredClone !== 'function') {
        globalThis.structuredClone = function(v) { return JSON.parse(JSON.stringify(v)); };
      }

      if (!globalThis._appMusicEjsFn) {
        if (!libJs || !coreJs) {
          throw new Error('Módulos EJS ausentes na inicialização');
        }
        var initScript = libJs +
          '\\nObject.assign(globalThis, lib);\\n' +
          'function require(name) { if (lib && lib[name]) return lib[name]; throw Error("missing " + name); }\\n' +
          coreJs;
        (0, eval)(initScript);
        globalThis._appMusicEjsFn = (typeof jsc === 'function') ? jsc : (jsc && jsc.default);
        if (typeof globalThis._appMusicEjsFn !== 'function') {
          throw new Error('Função jsc não encontrada no solver EJS');
        }
        globalThis._appMusicPreproc = Object.create(null);
      }

      var cached = globalThis._appMusicPreproc[playerUrl];
      var res;
      if (cached) {
        res = globalThis._appMusicEjsFn({
          type: 'preprocessed',
          preprocessed_player: cached,
          requests: requests
        });
      } else {
        if (!playerScript) {
          return JSON.stringify({ needsPlayerScript: true });
        }
        res = globalThis._appMusicEjsFn({
          type: 'player',
          player: playerScript,
          requests: requests,
          output_preprocessed: true
        });
        if (res && res.preprocessed_player) {
          globalThis._appMusicPreproc[playerUrl] = res.preprocessed_player;
        }
      }

      if (!res || res.type !== 'result') {
        throw new Error('Resposta inválida do solver EJS: ' + (res && res.type));
      }

      var solved = Object.create(null);
      var responses = res.responses || [];
      for (var i = 0; i < responses.length; i++) {
        var item = responses[i];
        if (item && item.type === 'result' && item.data) {
          var keys = Object.keys(item.data);
          for (var j = 0; j < keys.length; j++) {
            solved[keys[j]] = item.data[keys[j]];
          }
        }
      }

      return JSON.stringify({ solved: solved });
    """

    let arguments: [String: Any] = [
      "playerUrl": entry.playerUrl,
      "playerScript": entry.playerScript ?? NSNull(),
      "libJs": entry.libJs ?? NSNull(),
      "coreJs": entry.coreJs ?? NSNull(),
      "requests": entry.requests
    ]

    webView.callAsyncJavaScript(
      scriptBody,
      arguments: arguments,
      in: nil,
      in: .page
    ) { evalResult in
      switch evalResult {
      case .success(let value):
        if let jsonString = value as? String {
          completeOnce(jsonString)
        } else {
          completeOnce(FlutterError(
            code: "js_eval_failed",
            message: "Retorno inesperado do solver JS no iOS.",
            details: nil
          ))
        }
      case .failure(let error):
        completeOnce(FlutterError(
          code: "js_eval_failed",
          message: error.localizedDescription,
          details: nil
        ))
      }
    }
  }
}
