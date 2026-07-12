package dev.foldable_adaptive.android

import kotlin.math.max
import kotlin.math.min

data class WindowMetricsInput(
    val widthPx: Int,
    val heightPx: Int,
    val density: Float,
)

data class FoldFeatureInput(
    val left: Int,
    val top: Int,
    val right: Int,
    val bottom: Int,
    val axis: String,
    val state: String,
    val occlusion: String,
    val isSeparating: Boolean,
)

object WindowLayoutMapper {

    fun map(window: WindowMetricsInput, features: List<FoldFeatureInput>): Map<String, Any?> {
        val density = safeDensity(window.density)
        if (window.widthPx <= 0 || window.heightPx <= 0) {
            return unavailableMap()
        }

        val windowWidth = window.widthPx / density
        val windowHeight = window.heightPx / density

        val mappedFeatures = features.mapNotNull { mapFeature(it, window, density) }

        val posture = when {
            mappedFeatures.any { it["state"] == "halfOpened" } -> "halfOpened"
            mappedFeatures.isNotEmpty() -> "flat"
            else -> "unknown"
        }

        return mapOf(
            "schemaVersion" to 1,
            "available" to true,
            "isFoldable" to mappedFeatures.isNotEmpty(),
            "posture" to posture,
            "windowWidth" to windowWidth,
            "windowHeight" to windowHeight,
            "devicePixelRatio" to density,
            "capabilities" to mapOf(
                "foldability" to true,
                "posture" to true,
                "featureBounds" to true,
                "occlusion" to true,
                "separation" to true,
                "liveUpdates" to true,
            ),
            "features" to mappedFeatures,
        )
    }

    internal fun unavailableMap(density: Double = 1.0): Map<String, Any?> = mapOf(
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

    private fun safeDensity(density: Float): Double {
        val d = density.toDouble()
        return if (d.isFinite() && d > 0.0) d else 1.0
    }

    private fun mapFeature(
        feature: FoldFeatureInput,
        window: WindowMetricsInput,
        density: Double,
    ): Map<String, Any?>? {
        if (feature.left > feature.right || feature.top > feature.bottom) return null
        if (feature.axis !in setOf("vertical", "horizontal")) return null
        if (feature.state !in setOf("flat", "halfOpened")) return null
        if (feature.occlusion !in setOf("none", "full")) return null

        val left = max(feature.left, 0)
        val top = max(feature.top, 0)
        val right = min(feature.right, window.widthPx)
        val bottom = min(feature.bottom, window.heightPx)

        val widthPx = right - left
        val heightPx = bottom - top
        val originalWidthPx = feature.right - feature.left
        val originalHeightPx = feature.bottom - feature.top

        if (widthPx < 0 || heightPx < 0) return null
        if (widthPx == 0 && heightPx == 0) return null
        if (widthPx == 0 && originalWidthPx > 0) return null
        if (heightPx == 0 && originalHeightPx > 0) return null
        if (feature.axis == "vertical" && heightPx == 0) return null
        if (feature.axis == "horizontal" && widthPx == 0) return null

        return mapOf(
            "left" to left / density,
            "top" to top / density,
            "width" to widthPx / density,
            "height" to heightPx / density,
            "axis" to feature.axis,
            "state" to feature.state,
            "occlusion" to feature.occlusion,
            "isSeparating" to feature.isSeparating,
        )
    }
}
