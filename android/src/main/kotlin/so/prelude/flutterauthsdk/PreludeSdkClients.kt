package so.prelude.flutterauthsdk

import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.telephony.TelephonyManager
import so.prelude.android.sdk.Configuration
import so.prelude.android.sdk.Features
import so.prelude.android.sdk.Prelude
import java.net.URL
import java.util.concurrent.ConcurrentHashMap
import kotlin.time.Duration

private const val MANIFEST_SDK_KEY = "so.prelude.sdk_key"

/**
 * The signals SDK key: the Dart override when set, else the
 * `so.prelude.sdk_key` meta-data in the app's AndroidManifest. `null`
 * when neither is set.
 */
internal fun resolveSignalsSDKKey(context: Context, override: String?): String? {
    if (!override.isNullOrBlank()) return override
    return try {
        val info = context.packageManager.getApplicationInfo(
            context.packageName,
            PackageManager.GET_META_DATA,
        )
        info.metaData?.getString(MANIFEST_SDK_KEY)?.takeIf { it.isNotBlank() }
    } catch (_: PackageManager.NameNotFoundException) {
        null
    }
}

/**
 * Native `Prelude` clients keyed by SDK key, for the
 * `dispatchSignals` and `verifySilent` method-channel calls.
 *
 * Each client declares silent verification as implemented, so
 * Prelude may answer a verification created with this device's
 * Dispatch ID with `method: "silent"`.
 */
internal class PreludeSdkClients(private val context: Context) {
    private val clients = ConcurrentHashMap<String, Prelude>()

    private fun client(sdkKey: String): Prelude =
        clients.getOrPut(sdkKey) {
            Prelude(
                Configuration(
                    context = context.applicationContext,
                    sdkKey = sdkKey,
                    implementedFeatures = listOf(Features.SilentVerification),
                ),
            )
        }

    suspend fun dispatchSignals(sdkKey: String): String =
        client(sdkKey).dispatchSignals().getOrThrow()

    suspend fun verifySilent(sdkKey: String, url: URL, timeout: Duration): String =
        client(sdkKey).verifySilent(url, timeout).getOrThrow()

    fun clear() = clients.clear()

    /**
     * Whether mobile data could carry the silent verification request.
     * Prelude pins that request to cellular, bringing the network up
     * itself when Wi-Fi is the default, so this checks the SIM and the
     * mobile-data switch rather than the networks currently up. Answers
     * `true` when it cannot tell, so the caller still tries.
     */
    fun mobileDataAvailable(): Boolean {
        val telephony = context.getSystemService(TelephonyManager::class.java) ?: return true
        if (telephony.simState != TelephonyManager.SIM_STATE_READY) return false
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return true
        return runCatching { telephony.isDataEnabled }.getOrDefault(true)
    }
}
