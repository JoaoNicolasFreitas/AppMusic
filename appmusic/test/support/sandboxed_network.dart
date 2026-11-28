import 'dart:async';
import 'dart:convert';
import 'dart:io';

/// Rede de teste: só os servidores locais criados por [serve] respondem.
/// Qualquer outro destino (YouTube, Piped, 10.0.2.2, a porta 5000 real…) passa por
/// um proxy local que responde 502 — rápido e sem tocar a internet.
///
/// Instale depois de `TestWidgetsFlutterBinding.ensureInitialized()`, que coloca
/// seus próprios `HttpOverrides`.
class SandboxedNetwork {
  final Set<int> _allowedPorts = {};
  final List<HttpServer> _servers = [];
  late HttpServer _blackhole;
  HttpOverrides? _previous;

  Future<void> install() async {
    _blackhole = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _blackhole.listen((request) {
      request.response.statusCode = HttpStatus.badGateway;
      unawaited(request.response.close());
    }, onError: (_) {});
    _previous = HttpOverrides.current;
    HttpOverrides.global = _SandboxOverrides(this);
  }

  /// Sobe um servidor em 127.0.0.1 numa porta livre e devolve a URL base.
  Future<String> serve(
    FutureOr<void> Function(HttpRequest request) handler,
  ) async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    _servers.add(server);
    _allowedPorts.add(server.port);
    server.listen((request) async {
      try {
        await handler(request);
      } catch (_) {
        request.response.statusCode = HttpStatus.internalServerError;
      } finally {
        try {
          await request.response.close();
        } catch (_) {}
      }
    });
    return 'http://127.0.0.1:${server.port}';
  }

  Future<void> closeServers() async {
    for (final server in _servers) {
      await server.close(force: true);
    }
    _servers.clear();
    _allowedPorts.clear();
  }

  Future<void> uninstall() async {
    await closeServers();
    HttpOverrides.global = _previous;
    await _blackhole.close(force: true);
  }

  String _proxyFor(Uri uri) {
    final local = uri.host == '127.0.0.1' || uri.host == 'localhost';
    if (local && _allowedPorts.contains(uri.port)) return 'DIRECT';
    return 'PROXY 127.0.0.1:${_blackhole.port}';
  }
}

class _SandboxOverrides extends HttpOverrides {
  _SandboxOverrides(this._network);

  final SandboxedNetwork _network;

  @override
  HttpClient createHttpClient(SecurityContext? context) =>
      super.createHttpClient(context)..findProxy = _network._proxyFor;
}

/// Responde JSON.
Future<void> sendJson(
  HttpRequest request,
  Object body, {
  int status = 200,
}) async {
  request.response
    ..statusCode = status
    ..headers.contentType = ContentType.json
    ..write(jsonEncode(body));
}
