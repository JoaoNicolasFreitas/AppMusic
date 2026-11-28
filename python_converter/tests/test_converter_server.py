"""Testes do servidor HTTP do conversor (contrato usado pelo app — docs/contratos.md).

O módulo `converter` (yt-dlp + FFmpeg) é substituído por um falso antes do import,
então nenhum vídeo é baixado e as dependências pesadas não precisam estar instaladas.
"""

import json
import os
import sys
import threading
import time
import types
import urllib.error
import urllib.parse
import urllib.request

import pytest

sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


class FakeConverter(types.ModuleType):
    """Registra as chamadas e grava arquivos de verdade na pasta pedida."""

    def __init__(self):
        super().__init__("converter")
        self.calls = []
        self.info = {
            "id": "dQw4w9WgXcQ",
            "title": "Canção Ação",
            "uploader": "Artista X",
            "duration": 212,
            "thumbnail": "https://i.ytimg.com/vi/dQw4w9WgXcQ/maxresdefault.jpg",
            "formats_count": 3,
        }
        self.fail_with = None
        self.return_directory = False
        self.default_dir = None

    def _write(self, output_dir, name, payload):
        path = os.path.join(output_dir, name)
        with open(path, "wb") as handle:
            handle.write(payload)
        return output_dir if self.return_directory else path

    def extract_info(self, url):
        self.calls.append(("info", url))
        if self.fail_with:
            raise self.fail_with
        return self.info

    def download_audio_to_mp3(self, url, output_dir=None, quality="128"):
        self.calls.append(("mp3", url, output_dir, quality))
        if self.fail_with:
            raise self.fail_with
        return self._write(output_dir, "Canção Ação.mp3", b"ID3-mp3-bytes")

    def download_audio_to_m4a(self, url, output_dir=None):
        self.calls.append(("m4a", url, output_dir))
        if self.fail_with:
            raise self.fail_with
        return self._write(output_dir, "Canção Ação.m4a", b"m4a-bytes")

    def download_video_to_mp4(self, url, output_dir=None):
        self.calls.append(("mp4", url, output_dir))
        if self.fail_with:
            raise self.fail_with
        return self._write(output_dir, "Canção Ação.mp4", b"mp4-bytes-longer")

    def get_default_download_dir(self):
        return self.default_dir


fake = FakeConverter()
sys.modules["converter"] = fake

import converter_server  # noqa: E402  (precisa vir depois do falso)

YT = "https://www.youtube.com/watch?v=dQw4w9WgXcQ"


@pytest.fixture(autouse=True)
def reset_fake(tmp_path):
    fake.calls.clear()
    fake.fail_with = None
    fake.return_directory = False
    fake.default_dir = str(tmp_path / "padrao")
    os.makedirs(fake.default_dir, exist_ok=True)
    yield


@pytest.fixture(scope="module")
def base_url():
    converter_server.ConverterAPIHandler.log_message = lambda *args: None
    server = converter_server.ThreadedHTTPServer(
        ("127.0.0.1", 0), converter_server.ConverterAPIHandler
    )
    thread = threading.Thread(target=server.serve_forever, daemon=True)
    thread.start()
    yield f"http://127.0.0.1:{server.server_address[1]}"
    server.shutdown()
    server.server_close()


def get(url):
    try:
        with urllib.request.urlopen(url, timeout=10) as response:
            return response.status, dict(response.headers), response.read()
    except urllib.error.HTTPError as error:
        return error.code, dict(error.headers), error.read()


def post_json(url, payload):
    request = urllib.request.Request(
        url,
        data=json.dumps(payload).encode("utf-8"),
        headers={"Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(request, timeout=10) as response:
            return response.status, json.loads(response.read())
    except urllib.error.HTTPError as error:
        return error.code, json.loads(error.read())


def download_url(base, **params):
    return f"{base}/api/download?" + urllib.parse.urlencode(params)


# --- /health (o app usa para detectar o servidor) ---------------------------


@pytest.mark.parametrize("path", ["/", "/health", "/api/health"])
def test_health_routes_answer_ok_json(base_url, path):
    status, headers, body = get(base_url + path)
    assert status == 200
    assert headers["Access-Control-Allow-Origin"] == "*"
    data = json.loads(body)
    assert data["status"] == "ok"
    assert data["port"] == 5000


# --- /api/info --------------------------------------------------------------


def test_info_requires_url(base_url):
    status, _, body = get(base_url + "/api/info")
    assert status == 400
    assert json.loads(body) == {"error": "Parâmetro 'url' obrigatório.", "code": 400}


def test_info_returns_fields_the_app_reads(base_url):
    status, _, body = get(base_url + "/api/info?url=" + urllib.parse.quote(YT))
    assert status == 200
    data = json.loads(body)
    # DownloadResolver._resolveFromPythonServer lê exatamente estes campos.
    assert data["title"] == "Canção Ação"
    assert data["uploader"] == "Artista X"
    assert data["thumbnail"].endswith("maxresdefault.jpg")
    assert data["duration"] == 212
    assert fake.calls == [("info", YT)]


def test_info_failure_becomes_500_json(base_url):
    fake.fail_with = RuntimeError("vídeo privado")
    status, _, body = get(base_url + "/api/info?url=" + urllib.parse.quote(YT))
    assert status == 500
    assert json.loads(body)["error"] == "Erro ao consultar vídeo: vídeo privado"


# --- /api/download ----------------------------------------------------------


def test_download_requires_url(base_url):
    status, _, body = get(base_url + "/api/download?format=mp3")
    assert status == 400
    assert json.loads(body)["code"] == 400


def test_download_mp3_streams_file_with_quality(base_url):
    status, headers, body = get(download_url(base_url, url=YT, format="mp3", quality="192"))
    assert status == 200
    assert body == b"ID3-mp3-bytes"
    assert headers["Content-Type"] == "audio/mpeg"
    assert headers["Content-Length"] == str(len(b"ID3-mp3-bytes"))
    assert fake.calls[0][0] == "mp3"
    assert fake.calls[0][3] == "192"


def test_download_defaults_to_mp3_128(base_url):
    status, _, _ = get(download_url(base_url, url=YT))
    assert status == 200
    assert fake.calls[0][0] == "mp3"
    assert fake.calls[0][3] == "128"


@pytest.mark.parametrize(
    "fmt, kind, content_type, payload",
    [
        ("m4a", "m4a", "audio/mp4", b"m4a-bytes"),
        ("AAC", "m4a", "audio/mp4", b"m4a-bytes"),
        ("mp4", "mp4", "video/mp4", b"mp4-bytes-longer"),
    ],
)
def test_download_other_formats(base_url, fmt, kind, content_type, payload):
    status, headers, body = get(download_url(base_url, url=YT, format=fmt))
    assert status == 200
    assert body == payload
    assert headers["Content-Type"] == content_type
    assert fake.calls[0][0] == kind


def test_download_filename_header_keeps_ascii_and_utf8_versions(base_url):
    _, headers, _ = get(download_url(base_url, url=YT, format="mp3"))
    disposition = headers["Content-Disposition"]
    assert 'filename="Can__o_A__o.mp3"' in disposition
    assert "filename*=UTF-8''Can%C3%A7%C3%A3o%20A%C3%A7%C3%A3o.mp3" in disposition


def test_download_finds_file_when_converter_returns_the_folder(base_url):
    # download_audio_to_mp3 devolve a pasta quando não acha o arquivo esperado.
    fake.return_directory = True
    status, _, body = get(download_url(base_url, url=YT, format="mp3"))
    assert status == 200
    assert body == b"ID3-mp3-bytes"


def test_download_removes_temporary_folder(base_url):
    get(download_url(base_url, url=YT, format="mp3"))
    temp_dir = fake.calls[0][2]
    # A limpeza roda no `finally` do servidor, depois que o cliente já leu a resposta.
    deadline = time.monotonic() + 2
    while os.path.exists(temp_dir) and time.monotonic() < deadline:
        time.sleep(0.02)
    assert not os.path.exists(temp_dir)


def test_download_failure_becomes_500_json(base_url):
    fake.fail_with = RuntimeError("ffmpeg ausente")
    status, _, body = get(download_url(base_url, url=YT, format="mp3"))
    assert status == 500
    assert json.loads(body)["error"] == "Erro na conversão: ffmpeg ausente"


def test_unknown_get_route_is_404(base_url):
    status, _, body = get(base_url + "/api/nada")
    assert status == 404
    assert json.loads(body)["code"] == 404


# --- POST /api/convert ------------------------------------------------------


def test_convert_reports_each_url_result(base_url):
    def fail_second(url, output_dir=None, quality="128"):
        fake.calls.append(("mp3", url, output_dir, quality))
        if url.endswith("2"):
            raise RuntimeError("indisponível")
        return os.path.join(output_dir, "ok.mp3")

    original = fake.download_audio_to_mp3
    converter_server.download_audio_to_mp3 = fail_second
    try:
        status, data = post_json(base_url + "/api/convert", {"urls": ["u1", "u2"]})
    finally:
        converter_server.download_audio_to_mp3 = original

    assert status == 200
    assert data["results"] == [
        {"url": "u1", "status": "success", "file": "ok.mp3"},
        {"url": "u2", "status": "error", "message": "indisponível"},
    ]
    # Sem output_dir, usa a pasta padrão e qualidade 320.
    assert fake.calls[0][2] == fake.default_dir
    assert fake.calls[0][3] == "320"


def test_convert_accepts_single_url_string(base_url):
    status, data = post_json(base_url + "/api/convert", {"urls": "u1", "format": "m4a"})
    assert status == 200
    assert [r["status"] for r in data["results"]] == ["success"]
    assert fake.calls[0][0] == "m4a"


def test_convert_rejects_invalid_json(base_url):
    request = urllib.request.Request(
        base_url + "/api/convert", data=b"{nao-json", method="POST"
    )
    with pytest.raises(urllib.error.HTTPError) as error:
        urllib.request.urlopen(request, timeout=10)
    assert error.value.code == 400


@pytest.mark.xfail(
    strict=True,
    reason="B-09: /api/convert grava em qualquer output_dir enviado pela rede",
)
def test_convert_ignores_output_dir_from_client(base_url, tmp_path):
    outside = str(tmp_path / "fora")
    os.makedirs(outside)
    post_json(base_url + "/api/convert", {"urls": ["u1"], "output_dir": outside})
    assert fake.calls[0][2] == fake.default_dir
