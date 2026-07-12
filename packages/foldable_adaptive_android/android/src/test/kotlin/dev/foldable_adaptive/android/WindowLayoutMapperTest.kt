package dev.foldable_adaptive.android

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertNotNull
import kotlin.test.assertTrue

internal class WindowLayoutMapperTest {

    private fun featureMap(feature: Map<String, Any?>) = feature

    private fun expectedUnavailableMap(density: Double = 1.0) = mapOf(
        "schemaVersion" to 1,
        "available" to false,
        "isFoldable" to false,
        "posture" to "unknown",
        "windowWidth" to 0.0,
        "windowHeight" to 0.0,
        "devicePixelRatio" to density,
        "capabilities" to mapOf(
            "foldability" to false,
            "posture" to false,
            "featureBounds" to false,
            "occlusion" to false,
            "separation" to false,
            "liveUpdates" to false,
        ),
        "features" to emptyList<Any>(),
    )

    @Test
    fun noFeatures_emitsUnavailablePostureAndEmptyFeatures() {
        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 1080, heightPx = 2400, density = 2.5f),
            emptyList(),
        )

        assertEquals(1, result["schemaVersion"])
        assertEquals(true, result["available"])
        assertEquals(false, result["isFoldable"])
        assertEquals("unknown", result["posture"])
        assertEquals(1080.0 / 2.5, result["windowWidth"])
        assertEquals(2400.0 / 2.5, result["windowHeight"])
        assertEquals(2.5, result["devicePixelRatio"])

        val capabilities = result["capabilities"] as? Map<*, *>
        assertNotNull(capabilities)
        assertEquals(true, capabilities["foldability"])
        assertEquals(true, capabilities["posture"])
        assertEquals(true, capabilities["featureBounds"])
        assertEquals(true, capabilities["occlusion"])
        assertEquals(true, capabilities["separation"])
        assertEquals(true, capabilities["liveUpdates"])

        val features = result["features"] as? List<*>
        assertNotNull(features)
        assertTrue(features.isEmpty())
    }

    @Test
    fun verticalFlatFeature_mapsAxisAndState() {
        val feature = FoldFeatureInput(
            left = 500,
            top = 0,
            right = 520,
            bottom = 2400,
            axis = "vertical",
            state = "flat",
            occlusion = "none",
            isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 1080, heightPx = 2400, density = 2.0f),
            listOf(feature),
        )

        assertEquals(true, result["isFoldable"])
        assertEquals("flat", result["posture"])

        val mapped = (result["features"] as List<*>).first() as Map<*, *>
        assertEquals(500.0 / 2.0, mapped["left"])
        assertEquals(0.0, mapped["top"])
        assertEquals(20.0 / 2.0, mapped["width"])
        assertEquals(2400.0 / 2.0, mapped["height"])
        assertEquals("vertical", mapped["axis"])
        assertEquals("flat", mapped["state"])
        assertEquals("none", mapped["occlusion"])
        assertEquals(false, mapped["isSeparating"])
    }

    @Test
    fun horizontalHalfOpenedFeature_mapsAxisAndState() {
        val feature = FoldFeatureInput(
            left = 0,
            top = 1180,
            right = 2200,
            bottom = 1220,
            axis = "horizontal",
            state = "halfOpened",
            occlusion = "full",
            isSeparating = true,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 2200, heightPx = 2480, density = 2.75f),
            listOf(feature),
        )

        assertEquals("halfOpened", result["posture"])

        val mapped = (result["features"] as List<*>).first() as Map<*, *>
        assertEquals(0.0, mapped["left"])
        assertEquals(1180.0 / 2.75, mapped["top"])
        assertEquals(2200.0 / 2.75, mapped["width"])
        assertEquals(40.0 / 2.75, mapped["height"])
        assertEquals("horizontal", mapped["axis"])
        assertEquals("halfOpened", mapped["state"])
        assertEquals("full", mapped["occlusion"])
        assertEquals(true, mapped["isSeparating"])
    }

    @Test
    fun multipleFeatures_aggregatePostureIsHalfOpened() {
        val flat = FoldFeatureInput(
            left = 0, top = 0, right = 10, bottom = 100,
            axis = "vertical", state = "flat", occlusion = "none", isSeparating = false,
        )
        val halfOpened = FoldFeatureInput(
            left = 0, top = 50, right = 100, bottom = 60,
            axis = "horizontal", state = "halfOpened", occlusion = "full", isSeparating = true,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 100, heightPx = 100, density = 1.0f),
            listOf(flat, halfOpened),
        )

        assertEquals("halfOpened", result["posture"])
        assertEquals(2, (result["features"] as List<*>).size)
    }

    @Test
    fun multipleFlatFeatures_aggregatePostureIsFlat() {
        val a = FoldFeatureInput(
            left = 0, top = 0, right = 10, bottom = 100,
            axis = "vertical", state = "flat", occlusion = "none", isSeparating = false,
        )
        val b = FoldFeatureInput(
            left = 0, top = 90, right = 100, bottom = 100,
            axis = "horizontal", state = "flat", occlusion = "none", isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 100, heightPx = 100, density = 1.0f),
            listOf(a, b),
        )

        assertEquals("flat", result["posture"])
    }

    @Test
    fun nonzeroMetricsOrigin_isNotSubtracted() {
        val feature = FoldFeatureInput(
            left = 540, top = 0, right = 540, bottom = 2400,
            axis = "vertical", state = "flat", occlusion = "none", isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 1080, heightPx = 2400, density = 2.0f),
            listOf(feature),
        )

        val mapped = (result["features"] as List<*>).first() as Map<*, *>
        assertEquals(540.0 / 2.0, mapped["left"])
        assertEquals(0.0, mapped["top"])
        assertEquals(0.0, mapped["width"])
        assertEquals(2400.0 / 2.0, mapped["height"])
    }

    @Test
    fun clipping_keepsPartiallyVisibleBounds() {
        val feature = FoldFeatureInput(
            left = -10,
            top = 100,
            right = 50,
            bottom = 300,
            axis = "vertical",
            state = "flat",
            occlusion = "none",
            isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 200, heightPx = 400, density = 2.0f),
            listOf(feature),
        )

        val mapped = (result["features"] as List<*>).first() as Map<*, *>
        assertEquals(0.0, mapped["left"])
        assertEquals(100.0 / 2.0, mapped["top"])
        assertEquals(50.0 / 2.0, mapped["width"])
        assertEquals(200.0 / 2.0, mapped["height"])
    }

    @Test
    fun clipping_discardsOutsideGeometry() {
        val feature = FoldFeatureInput(
            left = -100,
            top = 500,
            right = -10,
            bottom = 600,
            axis = "vertical",
            state = "flat",
            occlusion = "none",
            isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 200, heightPx = 400, density = 1.0f),
            listOf(feature),
        )

        assertTrue((result["features"] as List<*>).isEmpty())
    }

    @Test
    fun zeroWidthVerticalCrease_isPreserved() {
        val feature = FoldFeatureInput(
            left = 540,
            top = 0,
            right = 540,
            bottom = 2400,
            axis = "vertical",
            state = "flat",
            occlusion = "none",
            isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 1080, heightPx = 2400, density = 3.0f),
            listOf(feature),
        )

        val mapped = (result["features"] as List<*>).first() as Map<*, *>
        assertEquals(0.0, mapped["width"])
        assertEquals(2400.0 / 3.0, mapped["height"])
    }

    @Test
    fun zeroHeightHorizontalCrease_isPreserved() {
        val feature = FoldFeatureInput(
            left = 0,
            top = 1200,
            right = 1080,
            bottom = 1200,
            axis = "horizontal",
            state = "flat",
            occlusion = "none",
            isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 1080, heightPx = 2400, density = 3.0f),
            listOf(feature),
        )

        val mapped = (result["features"] as List<*>).first() as Map<*, *>
        assertEquals(1080.0 / 3.0, mapped["width"])
        assertEquals(0.0, mapped["height"])
    }

    @Test
    fun invalidDensity_fallsBackToOne() {
        val feature = FoldFeatureInput(
            left = 0, top = 0, right = 100, bottom = 100,
            axis = "vertical", state = "flat", occlusion = "none", isSeparating = false,
        )

        for (density in listOf(Float.NaN, Float.NEGATIVE_INFINITY, 0f, -1f)) {
            val result = WindowLayoutMapper.map(
                WindowMetricsInput(widthPx = 100, heightPx = 100, density = density),
                listOf(feature),
            )

            assertEquals(1.0, result["devicePixelRatio"])
            assertEquals(100.0, result["windowWidth"])
            assertEquals(100.0, result["windowHeight"])

            val mapped = (result["features"] as List<*>).first() as Map<*, *>
            assertEquals(0.0, mapped["left"])
            assertEquals(0.0, mapped["top"])
            assertEquals(100.0, mapped["width"])
            assertEquals(100.0, mapped["height"])
        }
    }

    @Test
    fun capabilitiesMap_hasExactVersionOneKeys() {
        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 100, heightPx = 100, density = 1.0f),
            emptyList(),
        )

        val capabilities = result["capabilities"] as Map<*, *>
        assertEquals(
            setOf("foldability", "posture", "featureBounds", "occlusion", "separation", "liveUpdates"),
            capabilities.keys,
        )
    }

    @Test
    fun topLevelMap_hasExactVersionOneKeys() {
        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 100, heightPx = 100, density = 1.0f),
            emptyList(),
        )

        assertEquals(
            setOf(
                "schemaVersion", "available", "isFoldable", "posture",
                "windowWidth", "windowHeight", "devicePixelRatio",
                "capabilities", "features",
            ),
            result.keys,
        )
    }

    @Test
    fun featureMap_hasExactVersionOneKeys() {
        val feature = FoldFeatureInput(
            left = 0, top = 0, right = 10, bottom = 100,
            axis = "vertical", state = "flat", occlusion = "none", isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 100, heightPx = 100, density = 1.0f),
            listOf(feature),
        )

        val mapped = (result["features"] as List<*>).first() as Map<*, *>
        assertEquals(
            setOf("left", "top", "width", "height", "axis", "state", "occlusion", "isSeparating"),
            mapped.keys,
        )
    }

    @Test
    fun positiveWidthVerticalFeatureTouchingLeftBoundary_isDropped() {
        val feature = FoldFeatureInput(
            left = -20,
            top = 0,
            right = 0,
            bottom = 2400,
            axis = "vertical",
            state = "flat",
            occlusion = "none",
            isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 1080, heightPx = 2400, density = 1.0f),
            listOf(feature),
        )

        assertTrue((result["features"] as List<*>).isEmpty())
    }

    @Test
    fun positiveWidthVerticalFeatureTouchingRightBoundary_isDropped() {
        val feature = FoldFeatureInput(
            left = 1080,
            top = 0,
            right = 1100,
            bottom = 2400,
            axis = "vertical",
            state = "flat",
            occlusion = "none",
            isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 1080, heightPx = 2400, density = 1.0f),
            listOf(feature),
        )

        assertTrue((result["features"] as List<*>).isEmpty())
    }

    @Test
    fun positiveHeightHorizontalFeatureTouchingTopBoundary_isDropped() {
        val feature = FoldFeatureInput(
            left = 0,
            top = -20,
            right = 1080,
            bottom = 0,
            axis = "horizontal",
            state = "flat",
            occlusion = "none",
            isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 1080, heightPx = 2400, density = 1.0f),
            listOf(feature),
        )

        assertTrue((result["features"] as List<*>).isEmpty())
    }

    @Test
    fun positiveHeightHorizontalFeatureTouchingBottomBoundary_isDropped() {
        val feature = FoldFeatureInput(
            left = 0,
            top = 2400,
            right = 1080,
            bottom = 2420,
            axis = "horizontal",
            state = "flat",
            occlusion = "none",
            isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 1080, heightPx = 2400, density = 1.0f),
            listOf(feature),
        )

        assertTrue((result["features"] as List<*>).isEmpty())
    }

    @Test
    fun zeroWidthVerticalCreaseOnLeftBoundary_isPreserved() {
        val feature = FoldFeatureInput(
            left = 0,
            top = 0,
            right = 0,
            bottom = 2400,
            axis = "vertical",
            state = "flat",
            occlusion = "none",
            isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 1080, heightPx = 2400, density = 2.0f),
            listOf(feature),
        )

        val mapped = (result["features"] as List<*>).first() as Map<*, *>
        assertEquals(0.0, mapped["left"])
        assertEquals(0.0, mapped["width"])
        assertEquals(2400.0 / 2.0, mapped["height"])
    }

    @Test
    fun zeroHeightHorizontalCreaseOnTopBoundary_isPreserved() {
        val feature = FoldFeatureInput(
            left = 0,
            top = 0,
            right = 1080,
            bottom = 0,
            axis = "horizontal",
            state = "flat",
            occlusion = "none",
            isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 1080, heightPx = 2400, density = 2.0f),
            listOf(feature),
        )

        val mapped = (result["features"] as List<*>).first() as Map<*, *>
        assertEquals(0.0, mapped["top"])
        assertEquals(1080.0 / 2.0, mapped["width"])
        assertEquals(0.0, mapped["height"])
    }

    @Test
    fun zeroWidthHorizontalFeature_isDroppedAsAxisMismatch() {
        val feature = FoldFeatureInput(
            left = 540,
            top = 0,
            right = 540,
            bottom = 2400,
            axis = "horizontal",
            state = "flat",
            occlusion = "none",
            isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 1080, heightPx = 2400, density = 1.0f),
            listOf(feature),
        )

        assertTrue((result["features"] as List<*>).isEmpty())
    }

    @Test
    fun zeroHeightVerticalFeature_isDroppedAsAxisMismatch() {
        val feature = FoldFeatureInput(
            left = 0,
            top = 1200,
            right = 1080,
            bottom = 1200,
            axis = "vertical",
            state = "flat",
            occlusion = "none",
            isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 1080, heightPx = 2400, density = 1.0f),
            listOf(feature),
        )

        assertTrue((result["features"] as List<*>).isEmpty())
    }

    @Test
    fun invalidAxis_isDropped() {
        val invalid = FoldFeatureInput(
            left = 500, top = 0, right = 520, bottom = 2400,
            axis = "diagonal", state = "flat", occlusion = "none", isSeparating = false,
        )
        val valid = FoldFeatureInput(
            left = 500, top = 0, right = 520, bottom = 2400,
            axis = "vertical", state = "flat", occlusion = "none", isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 1080, heightPx = 2400, density = 1.0f),
            listOf(invalid, valid),
        )

        assertEquals(1, (result["features"] as List<*>).size)
        assertEquals("vertical", ((result["features"] as List<*>).first() as Map<*, *>)["axis"])
    }

    @Test
    fun invalidState_isDropped() {
        val invalid = FoldFeatureInput(
            left = 0, top = 1180, right = 2200, bottom = 1220,
            axis = "horizontal", state = "closed", occlusion = "full", isSeparating = true,
        )
        val valid = FoldFeatureInput(
            left = 0, top = 1180, right = 2200, bottom = 1220,
            axis = "horizontal", state = "halfOpened", occlusion = "full", isSeparating = true,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 2200, heightPx = 2480, density = 1.0f),
            listOf(invalid, valid),
        )

        assertEquals(1, (result["features"] as List<*>).size)
        assertEquals("halfOpened", ((result["features"] as List<*>).first() as Map<*, *>)["state"])
    }

    @Test
    fun invalidOcclusion_isDropped() {
        val invalid = FoldFeatureInput(
            left = 0, top = 1180, right = 2200, bottom = 1220,
            axis = "horizontal", state = "halfOpened", occlusion = "partial", isSeparating = true,
        )
        val valid = FoldFeatureInput(
            left = 0, top = 1180, right = 2200, bottom = 1220,
            axis = "horizontal", state = "halfOpened", occlusion = "full", isSeparating = true,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 2200, heightPx = 2480, density = 1.0f),
            listOf(invalid, valid),
        )

        assertEquals(1, (result["features"] as List<*>).size)
        assertEquals("full", ((result["features"] as List<*>).first() as Map<*, *>)["occlusion"])
    }

    @Test
    fun negativeWindowWidth_returnsUnavailable() {
        val feature = FoldFeatureInput(
            left = 0, top = 0, right = 100, bottom = 100,
            axis = "vertical", state = "flat", occlusion = "none", isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = -100, heightPx = 100, density = 1.0f),
            listOf(feature),
        )

        assertEquals(expectedUnavailableMap(), result)
    }

    @Test
    fun negativeWindowHeight_returnsUnavailable() {
        val feature = FoldFeatureInput(
            left = 0, top = 0, right = 100, bottom = 100,
            axis = "vertical", state = "flat", occlusion = "none", isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 100, heightPx = -100, density = 1.0f),
            listOf(feature),
        )

        assertEquals(expectedUnavailableMap(), result)
    }

    @Test
    fun zeroWindowWidth_returnsUnavailable() {
        val feature = FoldFeatureInput(
            left = 0, top = 0, right = 100, bottom = 100,
            axis = "vertical", state = "flat", occlusion = "none", isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 0, heightPx = 100, density = 1.0f),
            listOf(feature),
        )

        assertEquals(expectedUnavailableMap(), result)
    }

    @Test
    fun zeroWindowHeight_returnsUnavailable() {
        val feature = FoldFeatureInput(
            left = 0, top = 0, right = 100, bottom = 100,
            axis = "vertical", state = "flat", occlusion = "none", isSeparating = false,
        )

        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = 100, heightPx = 0, density = 1.0f),
            listOf(feature),
        )

        assertEquals(expectedUnavailableMap(), result)
    }

    @Test
    fun invalidWindowDimensions_capabilitiesAreAllFalse() {
        val result = WindowLayoutMapper.map(
            WindowMetricsInput(widthPx = -1, heightPx = -1, density = 2.0f),
            emptyList(),
        )

        val capabilities = result["capabilities"] as Map<*, *>
        assertEquals(false, capabilities["foldability"])
        assertEquals(false, capabilities["posture"])
        assertEquals(false, capabilities["featureBounds"])
        assertEquals(false, capabilities["occlusion"])
        assertEquals(false, capabilities["separation"])
        assertEquals(false, capabilities["liveUpdates"])
        assertEquals(1.0, result["devicePixelRatio"])
    }
}
