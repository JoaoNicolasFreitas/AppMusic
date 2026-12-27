package com.example.appmusic

import android.annotation.SuppressLint
import android.content.Context
import android.os.Handler
import android.os.Looper
import android.webkit.JavascriptInterface
import android.webkit.WebResourceRequest
import android.webkit.WebResourceResponse
import android.webkit.WebView
import android.webkit.WebViewClient
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import org.json.JSONObject
import java.io.ByteArrayInputStream
import java.util.UUID
import java.util.concurrent.ConcurrentHashMap

/**
 * Executa o solver EJS (yt-dlp/ejs) em um WebView headless offline no Android
 * para decifrar desafios `sig` e `n` do YouTube sem bloquear a UI nem depender
 * de binários externos.
 */
class JsChallengeBridge(private val context: Context) {
    private val mainHandler = Handler(Looper.getMainLooper())
    private var webView: WebView? = null
    private var pageReady = false
    private val pendingQueue = ArrayDeque<PendingEval>()
    private val payloads = ConcurrentHashMap<String, String>()
    private val inflight = ConcurrentHashMap<String, PendingEval>()

    private data class PendingEval(
        val callId: String,
        val payloadJson: String,
        val result: MethodChannel.Result,
        var timeoutRunnable: Runnable? = null,
    )

    val methodHandler = MethodChannel.MethodCallHandler { call, result ->
        when (call.method) {
            "solveYouTubeChallenge" -> handleSolveChallenge(call, result)
            else -> result.notImplemented()
        }
    }

    private fun handleSolveChallenge(call: MethodCall, result: MethodChannel.Result) {
        val playerUrl = call.argument<String>("playerUrl")
        val requests = call.argument<List<Map<String, Any?>>>("requests")
        if (playerUrl.isNullOrBlank() || requests.isNullOrEmpty()) {
            result.error("invalid_args", "Parâmetros de desafio JS inválidos.", null)
            return
        }

        val payload = JSONObject().apply {
            put("playerUrl", playerUrl)
            put("playerScript", call.argument<String>("playerScript") ?: JSONObject.NULL)
            put("libJs", call.argument<String>("libJs") ?: JSONObject.NULL)
            put("coreJs", call.argument<String>("coreJs") ?: JSONObject.NULL)
            put("requests", JSONArray(requests))
        }

        val callId = UUID.randomUUID().toString()
        val entry = PendingEval(callId, payload.toString(), result)

        mainHandler.post {
            try {
                ensureWebView()
                pendingQueue.addLast(entry)
                if (pageReady) {
                    drainQueue()
                }
            } catch (error: Exception) {
                result.error("webview_unavailable", error.message ?: "WebView indisponível.", null)
            }
        }
    }

    @SuppressLint("SetJavaScriptEnabled")
    private fun ensureWebView() {
        if (webView != null) return
        val wv = WebView(context.applicationContext)
        wv.settings.javaScriptEnabled = true
        wv.settings.domStorageEnabled = false
        wv.settings.allowFileAccess = false
        wv.settings.allowContentAccess = false
        wv.addJavascriptInterface(JsCallbackInterface(), "AppMusicJs")
        wv.webViewClient = object : WebViewClient() {
            override fun shouldInterceptRequest(
                view: WebView?,
                request: WebResourceRequest?,
            ): WebResourceResponse {
                // Bloqueia qualquer acesso de rede do WebView (sandbox puramente offline).
                return WebResourceResponse(
                    "text/plain",
                    "utf-8",
                    ByteArrayInputStream(ByteArray(0)),
                )
            }

            override fun onPageFinished(view: WebView?, url: String?) {
                pageReady = true
                drainQueue()
            }
        }
        webView = wv
        wv.loadDataWithBaseURL(
            null,
            "<!doctype html><html><head><meta charset=\"utf-8\"></head><body></body></html>",
            "text/html",
            "UTF-8",
            null,
        )
    }

    private fun drainQueue() {
        val wv = webView ?: return
        while (pendingQueue.isNotEmpty()) {
            val entry = pendingQueue.removeFirst()
            payloads[entry.callId] = entry.payloadJson
            inflight[entry.callId] = entry

            val timeout = Runnable {
                val timedOut = inflight.remove(entry.callId) ?: return@Runnable
                payloads.remove(entry.callId)
                timedOut.result.error("js_timeout", "Tempo esgotado ao decifrar assinatura do YouTube.", null)
            }
            entry.timeoutRunnable = timeout
            mainHandler.postDelayed(timeout, 20_000L)

            val safeId = JSONObject.quote(entry.callId)
            val script = """
                (function() {
                  var callId = $safeId;
                  try {
                    var raw = AppMusicJs.takePayload(callId);
                    if (!raw) throw new Error('Payload ausente');
                    var payload = JSON.parse(raw);

                    if (typeof structuredClone !== 'function') {
                      globalThis.structuredClone = function(v) { return JSON.parse(JSON.stringify(v)); };
                    }

                    if (!globalThis._appMusicEjsFn) {
                      if (!payload.libJs || !payload.coreJs) {
                        throw new Error('Módulos EJS ausentes na inicialização');
                      }
                      var initScript = payload.libJs +
                        '\nObject.assign(globalThis, lib);\n' +
                        'function require(name) { if (lib && lib[name]) return lib[name]; throw Error("missing " + name); }\n' +
                        payload.coreJs;
                      (0, eval)(initScript);
                      globalThis._appMusicEjsFn = (typeof jsc === 'function') ? jsc : (jsc && jsc.default);
                      if (typeof globalThis._appMusicEjsFn !== 'function') {
                        throw new Error('Função jsc não encontrada no solver EJS');
                      }
                      globalThis._appMusicPreproc = Object.create(null);
                    }

                    var cached = globalThis._appMusicPreproc[payload.playerUrl];
                    var res;
                    if (cached) {
                      res = globalThis._appMusicEjsFn({
                        type: 'preprocessed',
                        preprocessed_player: cached,
                        requests: payload.requests
                      });
                    } else {
                      if (!payload.playerScript) {
                        AppMusicJs.onSuccess(callId, JSON.stringify({ needsPlayerScript: true }));
                        return;
                      }
                      res = globalThis._appMusicEjsFn({
                        type: 'player',
                        player: payload.playerScript,
                        requests: payload.requests,
                        output_preprocessed: true
                      });
                      if (res && res.preprocessed_player) {
                        globalThis._appMusicPreproc[payload.playerUrl] = res.preprocessed_player;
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

                    AppMusicJs.onSuccess(callId, JSON.stringify({ solved: solved }));
                  } catch (err) {
                    var msg = (err && err.message) ? String(err.message) : String(err);
                    AppMusicJs.onError(callId, msg);
                  }
                })();
            """.trimIndent()
            wv.evaluateJavascript(script, null)
        }
    }

    private inner class JsCallbackInterface {
        @JavascriptInterface
        fun takePayload(callId: String): String = payloads.remove(callId) ?: ""

        @JavascriptInterface
        fun onSuccess(callId: String, jsonResult: String) {
            mainHandler.post {
                val entry = inflight.remove(callId) ?: return@post
                entry.timeoutRunnable?.let { mainHandler.removeCallbacks(it) }
                entry.result.success(jsonResult)
            }
        }

        @JavascriptInterface
        fun onError(callId: String, message: String) {
            mainHandler.post {
                val entry = inflight.remove(callId) ?: return@post
                entry.timeoutRunnable?.let { mainHandler.removeCallbacks(it) }
                entry.result.error("js_eval_failed", message, null)
            }
        }
    }

    fun detach() {
        mainHandler.post {
            for (entry in inflight.values) {
                entry.timeoutRunnable?.let { mainHandler.removeCallbacks(it) }
            }
            inflight.clear()
            pendingQueue.clear()
            payloads.clear()
            webView?.destroy()
            webView = null
            pageReady = false
        }
    }
}
