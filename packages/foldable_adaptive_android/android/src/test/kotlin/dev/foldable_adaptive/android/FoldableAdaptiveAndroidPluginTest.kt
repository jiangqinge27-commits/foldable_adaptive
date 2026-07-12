package dev.foldable_adaptive.android

import android.app.Activity
import android.content.Context
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.LifecycleOwner
import androidx.lifecycle.LifecycleRegistry
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import kotlin.test.AfterTest
import kotlin.test.BeforeTest
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertIs
import kotlin.test.assertNull
import kotlin.test.assertSame
import kotlin.test.assertTrue
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.ExperimentalCoroutinesApi
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.CompletableDeferred
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.MutableSharedFlow
import kotlinx.coroutines.flow.asSharedFlow
import kotlinx.coroutines.flow.emptyFlow
import kotlinx.coroutines.flow.flow
import kotlinx.coroutines.isActive
import kotlinx.coroutines.test.StandardTestDispatcher
import kotlinx.coroutines.test.advanceTimeBy
import kotlinx.coroutines.test.advanceUntilIdle
import kotlinx.coroutines.test.resetMain
import kotlinx.coroutines.test.runCurrent
import kotlinx.coroutines.test.runTest
import kotlinx.coroutines.test.setMain
import org.mockito.Mockito.`when`
import org.mockito.Mockito.mock
import org.mockito.Mockito.withSettings

@OptIn(ExperimentalCoroutinesApi::class)
internal class FoldableAdaptiveAndroidPluginTest {

    private val testDispatcher = StandardTestDispatcher()

    @BeforeTest
    fun setUp() {
        Dispatchers.setMain(testDispatcher)
    }

    @AfterTest
    fun tearDown() {
        Dispatchers.resetMain()
    }

    @Test
    fun pluginImplementsRequiredFlutterContracts() {
        val plugin: Any = FoldableAdaptiveAndroidPlugin()

        assertIs<FlutterPlugin>(plugin)
        assertIs<io.flutter.embedding.engine.plugins.activity.ActivityAware>(plugin)
        assertIs<MethodChannel.MethodCallHandler>(plugin)
        assertIs<EventChannel.StreamHandler>(plugin)
    }

    @Test
    fun getSnapshotWithoutActivity_completesUnavailable() = runTest(testDispatcher) {
        val plugin = createPlugin(FakeWindowSource())
        plugin.onAttachedToEngine(createEngineBinding())

        val result = RecordingResult()
        plugin.onMethodCall(MethodCall("getSnapshot", null), result)
        runCurrent()

        assertEquals(1, result.results.size)
        assertEquals(false, (result.results.first() as Map<*, *>)["available"])
        assertEquals("unknown", (result.results.first() as Map<*, *>)["posture"])
    }

    @Test
    fun engineDetach_clearsActivitySourceSinkAndScope() = runTest(testDispatcher) {
        val source = SharedFlowSource()
        val plugin = createPlugin(source)
        val binding = createEngineBinding()
        plugin.onAttachedToEngine(binding)

        val (activity, owner) = createLifecycleActivity()
        plugin.onAttachedToActivity(createActivityBinding(activity))

        val sink = RecordingSink()
        plugin.onListen(null, sink)
        owner.registry.currentState = Lifecycle.State.STARTED
        runCurrent()

        assertTrue(plugin.pluginScope?.isActive == true)
        assertSame(activity, plugin.activity)
        assertSame(activity as LifecycleOwner, plugin.lifecycleOwner)
        assertSame(source, plugin.windowSource)
        assertSame(sink, plugin.eventSink)
        assertTrue(plugin.activeCollection?.isActive == true)

        plugin.onDetachedFromEngine(binding)
        advanceUntilIdle()

        assertNull(plugin.pluginScope)
        assertNull(plugin.activity)
        assertNull(plugin.lifecycleOwner)
        assertNull(plugin.windowSource)
        assertNull(plugin.eventSink)
        assertNull(plugin.activeCollection)
        assertNull(plugin.methodChannel)
        assertNull(plugin.eventChannel)
        assertNull(plugin.applicationContext)
    }

    @Test
    fun engineReattach_getSnapshotCompletesAgain() = runTest(testDispatcher) {
        val source = FakeWindowSource(snapshotProvider = { availableSnapshot })
        val plugin = createPlugin(source)
        val binding = createEngineBinding()

        plugin.onAttachedToEngine(binding)
        plugin.onDetachedFromEngine(binding)
        plugin.onAttachedToEngine(binding)

        val (activity, _) = createLifecycleActivity()
        plugin.onAttachedToActivity(createActivityBinding(activity))

        val result = RecordingResult()
        plugin.onMethodCall(MethodCall("getSnapshot", null), result)
        runCurrent()

        assertEquals(1, result.results.size)
        assertEquals(availableSnapshot, result.results.first())
    }

    @Test
    fun activityGenerationChange_invalidatesStaleGetSnapshot() = runTest(testDispatcher) {
        val deferred = CompletableDeferred<Map<String, Any?>>()
        val source = FakeWindowSource(snapshotProvider = { deferred.await() })
        val plugin = createPlugin(source)
        val binding = createEngineBinding()
        plugin.onAttachedToEngine(binding)

        val (activityA, _) = createLifecycleActivity()
        plugin.onAttachedToActivity(createActivityBinding(activityA))

        val result = RecordingResult()
        plugin.onMethodCall(MethodCall("getSnapshot", null), result)
        runCurrent()

        assertTrue(result.results.isEmpty())

        plugin.onDetachedFromActivityForConfigChanges()
        val (activityB, _) = createLifecycleActivity()
        plugin.onReattachedToActivityForConfigChanges(createActivityBinding(activityB))

        deferred.complete(availableSnapshot)
        runCurrent()

        assertEquals(1, result.results.size)
        assertEquals(false, (result.results.first() as Map<*, *>)["available"])
    }

    @Test
    fun detachedEngine_getSnapshotDoesNotComplete() = runTest(testDispatcher) {
        val deferred = CompletableDeferred<Map<String, Any?>>()
        val source = FakeWindowSource(snapshotProvider = { deferred.await() })
        val plugin = createPlugin(source)
        val binding = createEngineBinding()
        plugin.onAttachedToEngine(binding)

        val (activity, _) = createLifecycleActivity()
        plugin.onAttachedToActivity(createActivityBinding(activity))

        val result = RecordingResult()
        plugin.onMethodCall(MethodCall("getSnapshot", null), result)
        runCurrent()

        assertTrue(result.results.isEmpty())

        plugin.onDetachedFromEngine(binding)
        deferred.complete(availableSnapshot)
        runCurrent()

        assertTrue(result.results.isEmpty())
    }

    @Test
    fun getSnapshotCompletesExactlyOnce() = runTest(testDispatcher) {
        val source = FakeWindowSource(snapshotProvider = { availableSnapshot })
        val plugin = createPlugin(source)
        plugin.onAttachedToEngine(createEngineBinding())

        val (activity, _) = createLifecycleActivity()
        plugin.onAttachedToActivity(createActivityBinding(activity))

        val result = RecordingResult()
        plugin.onMethodCall(MethodCall("getSnapshot", null), result)
        advanceUntilIdle()

        assertEquals(1, result.results.size)
        assertEquals(availableSnapshot, result.results.first())
    }

    @Test
    fun cancelAndReattach_invalidatesStaleEventSession() = runTest(testDispatcher) {
        val source = SharedFlowSource()
        val plugin = createPlugin(source)
        plugin.onAttachedToEngine(createEngineBinding())

        val (activityA, ownerA) = createLifecycleActivity()
        plugin.onAttachedToActivity(createActivityBinding(activityA))

        val sinkA = RecordingSink()
        plugin.onListen(null, sinkA)
        ownerA.registry.currentState = Lifecycle.State.STARTED
        runCurrent()

        plugin.onCancel(null)

        val (activityB, ownerB) = createLifecycleActivity()
        plugin.onReattachedToActivityForConfigChanges(createActivityBinding(activityB))
        val sinkB = RecordingSink()
        plugin.onListen(null, sinkB)
        ownerB.registry.currentState = Lifecycle.State.STARTED
        runCurrent()

        source.shared.emit(availableSnapshot)
        runCurrent()

        assertTrue(sinkA.events.isEmpty())
        assertEquals(1, sinkB.events.size)
        assertEquals(availableSnapshot, sinkB.events.first())

        plugin.onCancel(null)
        runCurrent()
    }

    @Test
    fun duplicateOnListen_isIgnored() = runTest(testDispatcher) {
        val source = SharedFlowSource()
        val plugin = createPlugin(source)
        plugin.onAttachedToEngine(createEngineBinding())

        val (activity, owner) = createLifecycleActivity()
        plugin.onAttachedToActivity(createActivityBinding(activity))

        val sinkA = RecordingSink()
        val sinkB = RecordingSink()
        plugin.onListen(null, sinkA)
        owner.registry.currentState = Lifecycle.State.STARTED
        runCurrent()

        source.shared.emit(availableSnapshot)
        runCurrent()

        plugin.onListen(null, sinkB)
        runCurrent()

        assertSame(sinkA, plugin.eventSink)
        assertEquals(1, sinkA.events.size)
        assertTrue(sinkB.events.isEmpty())

        plugin.onCancel(null)
        runCurrent()
    }

    @Test
    fun sourceFailure_emitsUnavailableAndRestarts() = runTest(testDispatcher) {
        val source = RestartingWindowSource()
        val plugin = createPlugin(source)
        plugin.onAttachedToEngine(createEngineBinding())

        val (activity, owner) = createLifecycleActivity()
        plugin.onAttachedToActivity(createActivityBinding(activity))

        val sink = RecordingSink()
        plugin.onListen(null, sink)
        owner.registry.currentState = Lifecycle.State.STARTED
        runCurrent()

        assertEquals(2, sink.events.size)
        assertEquals(availableSnapshot, sink.events[0])
        assertEquals(false, (sink.events[1] as Map<*, *>)["available"])

        advanceTimeBy(FoldableAdaptiveAndroidPlugin.EVENT_RETRY_DELAY_MS)
        runCurrent()

        source.resumed.emit(availableSnapshot)
        runCurrent()

        assertEquals(3, sink.events.size)
        assertEquals(availableSnapshot, sink.events[2])

        plugin.onCancel(null)
        runCurrent()
    }

    @Test
    fun nonLifecycleOwner_liveUpdatesFalseAndNoCollector() = runTest(testDispatcher) {
        val source = FakeWindowSource(snapshotProvider = { availableSnapshot })
        val plugin = createPlugin(source)
        plugin.onAttachedToEngine(createEngineBinding())

        val activity = mock(Activity::class.java)
        plugin.onAttachedToActivity(createActivityBinding(activity))

        val result = RecordingResult()
        plugin.onMethodCall(MethodCall("getSnapshot", null), result)
        advanceUntilIdle()

        assertEquals(1, result.results.size)
        val capabilities = (result.results.first() as Map<*, *>)["capabilities"] as Map<*, *>
        assertEquals(false, capabilities["liveUpdates"])

        val sink = RecordingSink()
        plugin.onListen(null, sink)
        advanceUntilIdle()

        assertNull(plugin.activeCollection)
        assertTrue(sink.events.isEmpty())
    }

    private fun createPlugin(source: FakeWindowSource): FoldableAdaptiveAndroidPlugin {
        return FoldableAdaptiveAndroidPlugin(
            sourceFactory = { source },
            scopeFactory = { CoroutineScope(SupervisorJob() + testDispatcher) },
        )
    }

    private fun createPlugin(source: WindowSource): FoldableAdaptiveAndroidPlugin {
        return FoldableAdaptiveAndroidPlugin(
            sourceFactory = { source },
            scopeFactory = { CoroutineScope(SupervisorJob() + testDispatcher) },
        )
    }

    private fun createEngineBinding(): FlutterPlugin.FlutterPluginBinding {
        val binding = mock(FlutterPlugin.FlutterPluginBinding::class.java)
        `when`(binding.applicationContext).thenReturn(mock(Context::class.java))
        `when`(binding.binaryMessenger).thenReturn(mock(BinaryMessenger::class.java))
        return binding
    }

    private fun createActivityBinding(activity: Activity): ActivityPluginBinding {
        val binding = mock(ActivityPluginBinding::class.java)
        `when`(binding.activity).thenReturn(activity)
        return binding
    }

    private fun createLifecycleActivity(): Pair<Activity, FakeLifecycleOwner> {
        val owner = FakeLifecycleOwner()
        val activity = mock(
            Activity::class.java,
            withSettings().extraInterfaces(LifecycleOwner::class.java),
        )
        `when`((activity as LifecycleOwner).lifecycle).thenReturn(owner.registry)
        return activity to owner
    }

    private class FakeLifecycleOwner : LifecycleOwner {
        val registry = LifecycleRegistry.createUnsafe(this)
        override val lifecycle: Lifecycle get() = registry
    }

    private class RecordingResult : MethodChannel.Result {
        val results = mutableListOf<Any?>()

        override fun success(result: Any?) {
            results.add(result)
        }

        override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
            results.add(mapOf("error" to errorCode, "message" to errorMessage))
        }

        override fun notImplemented() {
            results.add(mapOf("error" to "notImplemented"))
        }
    }

    private class RecordingSink : EventChannel.EventSink {
        val events = mutableListOf<Any?>()

        override fun success(event: Any?) {
            events.add(event)
        }

        override fun error(errorCode: String, errorMessage: String?, errorDetails: Any?) {
            events.add(mapOf("error" to errorCode))
        }

        override fun endOfStream() {
            events.add("endOfStream")
        }
    }

    private class FakeWindowSource(
        var snapshotProvider: suspend () -> Map<String, Any?> = { WindowLayoutMapper.unavailableMap() },
    ) : WindowSource {
        override suspend fun currentSnapshot(): Map<String, Any?> = snapshotProvider()
        override fun events(): Flow<Map<String, Any?>> = emptyFlow()
    }

    private class SharedFlowSource : WindowSource {
        val shared = MutableSharedFlow<Map<String, Any?>>()
        override suspend fun currentSnapshot(): Map<String, Any?> = WindowLayoutMapper.unavailableMap()
        override fun events(): Flow<Map<String, Any?>> = shared.asSharedFlow()
    }

    private class RestartingWindowSource : WindowSource {
        private var eventCalls = 0
        val resumed = MutableSharedFlow<Map<String, Any?>>()

        override suspend fun currentSnapshot(): Map<String, Any?> =
            WindowLayoutMapper.unavailableMap()

        override fun events(): Flow<Map<String, Any?>> {
            eventCalls++
            if (eventCalls == 1) {
                return flow {
                    emit(availableSnapshot)
                    throw RuntimeException("boom")
                }
            }
            return resumed.asSharedFlow()
        }
    }

}

private val availableSnapshot = mapOf(
    "schemaVersion" to 1,
    "available" to true,
    "isFoldable" to true,
    "posture" to "flat",
    "windowWidth" to 400.0,
    "windowHeight" to 800.0,
    "devicePixelRatio" to 2.0,
    "capabilities" to mapOf(
        "foldability" to true,
        "posture" to true,
        "featureBounds" to true,
        "occlusion" to true,
        "separation" to true,
        "liveUpdates" to true,
    ),
    "features" to emptyList<Any>(),
)
