// PreludeFlutterAuthSdkPlugin
//
// Android plugin for the Flutter Auth SDK. Bridges the Dart
// `PreludeAuthClient` API onto the native auth client.
//
// One Dart instance maps to one native client, looked up by the `handle`
// string the Dart side stamps at construction. Clients are created lazily
// and reused so DPoP keys, refresh tokens, and the access-token cache stay
// stable across calls.
//
// In-flight step-up challenges are cached natively (see [ClientRegistry]),
// so the bearer challenge token never crosses the channel.

package so.prelude.flutterauthsdk

import android.app.Activity
import android.content.Context
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import io.flutter.plugin.common.MethodChannel.Result
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

class PreludeFlutterAuthSdkPlugin :
    FlutterPlugin,
    ActivityAware,
    MethodCallHandler {
    private lateinit var channel: MethodChannel

    /**
     * Scope for async dispatch. `SupervisorJob` so one failure doesn't
     * cascade; `Dispatchers.IO` for blocking SharedPreferences + Keystore work.
     */
    private val scope: CoroutineScope = CoroutineScope(SupervisorJob() + Dispatchers.IO)

    /**
     * `FlutterResult` callbacks must fire on the main thread; a [Handler]
     * avoids the `Dispatchers.Main` artifact.
     */
    private val mainHandler = Handler(Looper.getMainLooper())

    /**
     * Application context captured at engine attach. `@Volatile` so
     * the detach write publishes immediately to in-flight method
     * calls reading on the IO dispatcher.
     */
    @Volatile
    private var androidContext: Context? = null

    /**
     * Hosting Activity, when the engine is attached to one. Passkey
     * ceremonies need it: the Credential Manager presents a system
     * sheet, which the application context can't launch. `@Volatile`
     * so an attach/detach write publishes immediately to in-flight
     * method calls reading on the IO dispatcher.
     */
    @Volatile
    private var activity: Activity? = null

    private val registry = ClientRegistry()

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel = MethodChannel(binding.binaryMessenger, "prelude_so_flutter_auth_sdk")
        channel.setMethodCallHandler(this)
        androidContext = binding.applicationContext
    }

    override fun onMethodCall(call: MethodCall, result: Result) {
        // Methods that don't need a native client live on the
        // synchronous side so we don't pay for a coroutine hop.
        when (call.method) {
            "getPlatformVersion" -> {
                result.success("Android ${Build.VERSION.RELEASE}")
                return
            }
            "dispose" -> {
                handleDispose(call, result)
                return
            }
        }

        // Reject unknown methods before resolving the client.
        // Otherwise a typo'd method name would still mint DPoP keys
        // and read SharedPreferences just to answer "not implemented".
        if (call.method !in ASYNC_METHODS) {
            result.notImplemented()
            return
        }

        val args = call.arguments as? Map<*, *>
        val handle = args?.get("handle") as? String
        val configRaw = args?.get("config") as? Map<*, *>
        if (args == null || handle == null || configRaw == null) {
            result.error("bad_request", "${call.method}: malformed arguments", null)
            return
        }

        val context = androidContext
        if (context == null) {
            result.error("bad_request", "${call.method}: plugin detached", null)
            return
        }

        // Off the main thread: `resolveClient` hydrates SharedPreferences and
        // probes AndroidKeystore, which would block the Flutter messenger thread.
        scope.launch {
            try {
                val client = registry.resolveClient(context, handle, configRaw)
                deliverSuccess(
                    dispatch(call, args, handle, client, registry, context) { activity },
                    result,
                )
            } catch (e: CancellationException) {
                // Left without a reply only on engine teardown, when the channel is gone too.
                throw e
            } catch (e: Throwable) {
                deliverError(e, result)
            }
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        scope.cancel()
        registry.clear()
        androidContext = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    private fun handleDispose(call: MethodCall, result: Result) {
        val args = call.arguments as? Map<*, *>
        val handle = args?.get("handle") as? String
        if (handle == null) {
            result.error("bad_request", "dispose: malformed arguments", null)
            return
        }
        registry.dispose(handle)
        result.success(null)
    }

    /**
     * Forward `value` to `result` on the platform (main) thread.
     * Synchronous call sites already run on main; only async
     * dispatch needs the Handler hop.
     */
    private fun deliverSuccess(value: Any?, result: Result) {
        if (Looper.myLooper() == Looper.getMainLooper()) {
            result.success(value)
        } else {
            mainHandler.post { result.success(value) }
        }
    }

    private fun deliverError(error: Throwable, result: Result) {
        val mapped = mapError(error)
        if (Looper.myLooper() == Looper.getMainLooper()) {
            result.error(mapped.code, mapped.message, null)
        } else {
            mainHandler.post { result.error(mapped.code, mapped.message, null) }
        }
    }
}
