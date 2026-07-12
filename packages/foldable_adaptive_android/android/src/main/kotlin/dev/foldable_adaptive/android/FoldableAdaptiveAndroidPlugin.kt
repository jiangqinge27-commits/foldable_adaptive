package dev.foldable_adaptive.android

import android.app.Activity
import android.content.Context
import androidx.lifecycle.DefaultLifecycleObserver
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleOwner
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.delay
import kotlinx.coroutines.isActive
import kotlinx.coroutines.launch
import kotlinx.coroutines.withTimeoutOrNull

class FoldableAdaptiveAndroidPlugin
internal constructor(
    private val sourceFactory: (Activity) -> WindowSource,
    private val scopeFactory: () -> CoroutineScope,
) : FlutterPlugin, ActivityAware, MethodChannel.MethodCallHandler, EventChannel.StreamHandler {

    constructor() : this(::AndroidWindowSource, Companion::defaultScope)

    internal var methodChannel: MethodChannel? = null
    internal var eventChannel: EventChannel? = null
    internal var applicationContext: Context? = null
    internal var activity: Activity? = null
    internal var lifecycleOwner: LifecycleOwner? = null
    internal var windowSource: WindowSource? = null
    internal var eventSink: EventChannel.EventSink? = null
    internal var pluginScope: CoroutineScope? = null
    internal var activeCollection: Job? = null

    internal var engineGeneration: Int = 0
    internal var activityGeneration: Int = 0
    internal var eventSessionToken: Int = 0

    private val lifecycleObserver = object : DefaultLifecycleObserver {
        override fun onStart(owner: LifecycleOwner) {
            maybeStartCollecting()
        }

        override fun onResume(owner: LifecycleOwner) {
            maybeStartCollecting()
        }

        override fun onPause(owner: LifecycleOwner) {
            stopCollecting()
        }

        override fun onStop(owner: LifecycleOwner) {
            stopCollecting()
        }

        override fun onDestroy(owner: LifecycleOwner) {
            stopCollecting()
        }
    }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        applicationContext = binding.applicationContext
        methodChannel = MethodChannel(binding.binaryMessenger, METHOD_CHANNEL_NAME).also {
            it.setMethodCallHandler(this)
        }
        eventChannel = EventChannel(binding.binaryMessenger, EVENT_CHANNEL_NAME).also {
            it.setStreamHandler(this)
        }
        pluginScope = scopeFactory()
        engineGeneration++
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        cleanup()
        methodChannel?.setMethodCallHandler(null)
        eventChannel?.setStreamHandler(null)
        methodChannel = null
        eventChannel = null
        applicationContext = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        attachActivity(binding.activity)
    }

    override fun onDetachedFromActivityForConfigChanges() {
        detachActivity()
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        attachActivity(binding.activity)
    }

    override fun onDetachedFromActivity() {
        detachActivity()
    }

    private fun attachActivity(newActivity: Activity) {
        lifecycleOwner?.lifecycle?.removeObserver(lifecycleObserver)
        stopCollecting()
        activity = newActivity
        lifecycleOwner = newActivity as? LifecycleOwner
        windowSource = sourceFactory(newActivity)
        activityGeneration++
        eventSessionToken++
        lifecycleOwner?.lifecycle?.addObserver(lifecycleObserver)
        maybeStartCollecting()
    }

    private fun detachActivity() {
        lifecycleOwner?.lifecycle?.removeObserver(lifecycleObserver)
        stopCollecting()
        lifecycleOwner = null
        windowSource = null
        activity = null
        activityGeneration++
        eventSessionToken++
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "getSnapshot" -> {
                val scope = pluginScope
                if (scope == null || !scope.isActive) {
                    result.success(WindowLayoutMapper.unavailableMap())
                    return
                }
                scope.launch { handleGetSnapshot(result) }
            }

            else -> result.notImplemented()
        }
    }

    private suspend fun handleGetSnapshot(result: MethodChannel.Result) {
        val scope = pluginScope ?: return
        if (!scope.isActive) return
        val engineGenAtCall = engineGeneration
        val activityAtCall = activity
        val activityGenAtCall = activityGeneration

        if (activityAtCall == null) {
            if (engineStillAttached(engineGenAtCall)) {
                result.success(WindowLayoutMapper.unavailableMap())
            }
            return
        }

        val snapshot = try {
            withTimeoutOrNull(SNAPSHOT_TIMEOUT_MS) {
                windowSource?.currentSnapshot()
            } ?: WindowLayoutMapper.unavailableMap()
        } catch (e: CancellationException) {
            throw e
        } catch (_: Throwable) {
            WindowLayoutMapper.unavailableMap()
        }

        if (!scope.isActive) return
        if (engineGeneration != engineGenAtCall) return
        if (activityGeneration != activityGenAtCall || activityAtCall !== activity) {
            if (engineStillAttached(engineGenAtCall)) {
                result.success(WindowLayoutMapper.unavailableMap())
            }
            return
        }

        result.success(snapshot.withLiveUpdates(activityAtCall as? LifecycleOwner))
    }

    private fun engineStillAttached(gen: Int): Boolean =
        gen == engineGeneration && pluginScope?.isActive == true

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        if (eventSink != null) return
        eventSink = events
        eventSessionToken++
        maybeStartCollecting()
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
        stopCollecting()
    }

    private fun maybeStartCollecting() {
        val owner = lifecycleOwner ?: return
        if (!owner.lifecycle.currentState.isAtLeast(Lifecycle.State.STARTED)) return
        val currentActivity = activity ?: return
        val currentSource = windowSource ?: return
        val sink = eventSink ?: return
        val scope = pluginScope ?: return
        if (!scope.isActive) return
        if (activeCollection?.isActive == true) return

        eventSessionToken++
        val token = eventSessionToken
        val engineGen = engineGeneration
        val session = EventSession(
            token = token,
            activity = currentActivity,
            sink = sink,
            engineGeneration = engineGen,
            lifecycleOwner = owner,
            source = currentSource,
            plugin = this,
        )
        activeCollection = scope.launch {
            while (isActive && session.isCurrent()) {
                try {
                    session.source.events().collect { snapshot ->
                        if (session.isCurrent()) {
                            session.sink.success(snapshot.withLiveUpdates(session.lifecycleOwner))
                        }
                    }
                    // WindowInfoTracker is expected to be long-lived. A
                    // normal completion is not an error and must not spin.
                    return@launch
                } catch (e: CancellationException) {
                    throw e
                } catch (_: Throwable) {
                    if (session.isCurrent()) {
                        session.sink.success(WindowLayoutMapper.unavailableMap())
                    }
                    delay(EVENT_RETRY_DELAY_MS)
                }
            }
        }
    }

    private fun stopCollecting() {
        activeCollection?.cancel()
        activeCollection = null
        eventSessionToken++
    }

    private fun cleanup() {
        lifecycleOwner?.lifecycle?.removeObserver(lifecycleObserver)
        stopCollecting()
        eventSink = null
        activity = null
        lifecycleOwner = null
        windowSource = null
        pluginScope?.cancel()
        pluginScope = null
        engineGeneration++
    }

    private fun Map<String, Any?>.withLiveUpdates(owner: LifecycleOwner?): Map<String, Any?> {
        if (owner != null) return this
        val capabilities = mutableMapOf<String, Any?>()
        val rawCapabilities = this["capabilities"]
        if (rawCapabilities is Map<*, *>) {
            for ((key, value) in rawCapabilities) {
                if (key is String) capabilities[key] = value
            }
        }
        capabilities["liveUpdates"] = false
        return this.toMutableMap().apply { put("capabilities", capabilities.toMap()) }
    }

    private class EventSession(
        val token: Int,
        val activity: Activity,
        val sink: EventChannel.EventSink,
        val engineGeneration: Int,
        val lifecycleOwner: LifecycleOwner,
        val source: WindowSource,
        private val plugin: FoldableAdaptiveAndroidPlugin,
    ) {
        fun isCurrent(): Boolean =
            token == plugin.eventSessionToken &&
                activity === plugin.activity &&
                sink === plugin.eventSink &&
                engineGeneration == plugin.engineGeneration
    }

    companion object {
        private const val METHOD_CHANNEL_NAME = "dev.foldable_adaptive/methods"
        private const val EVENT_CHANNEL_NAME = "dev.foldable_adaptive/events"
        private const val SNAPSHOT_TIMEOUT_MS = 2000L
        internal const val EVENT_RETRY_DELAY_MS = 500L

        private fun defaultScope(): CoroutineScope =
            CoroutineScope(SupervisorJob() + Dispatchers.Main.immediate)
    }
}
