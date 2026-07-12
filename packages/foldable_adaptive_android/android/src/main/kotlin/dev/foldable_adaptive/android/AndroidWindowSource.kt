package dev.foldable_adaptive.android

import android.app.Activity
import androidx.window.layout.FoldingFeature
import androidx.window.layout.WindowInfoTracker
import androidx.window.layout.WindowLayoutInfo
import androidx.window.layout.WindowMetricsCalculator
import kotlinx.coroutines.flow.Flow
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.flow.map

internal class AndroidWindowSource(private val activity: Activity) : WindowSource {

    override suspend fun currentSnapshot(): Map<String, Any?> = try {
        val info = WindowInfoTracker.getOrCreate(activity).windowLayoutInfo(activity).first()
        val metrics = WindowMetricsCalculator.getOrCreate().computeCurrentWindowMetrics(activity)
        WindowLayoutMapper.map(
            WindowMetricsInput(
                widthPx = metrics.bounds.width(),
                heightPx = metrics.bounds.height(),
                density = activity.resources.displayMetrics.density,
            ),
            info.toFoldFeatureInputs(),
        )
    } catch (e: kotlinx.coroutines.CancellationException) {
        throw e
    } catch (_: Throwable) {
        WindowLayoutMapper.unavailableMap()
    }

    override fun events(): Flow<Map<String, Any?>> =
        WindowInfoTracker.getOrCreate(activity).windowLayoutInfo(activity)
            .map { info ->
                val metrics = WindowMetricsCalculator.getOrCreate().computeCurrentWindowMetrics(activity)
                WindowLayoutMapper.map(
                    WindowMetricsInput(
                        widthPx = metrics.bounds.width(),
                        heightPx = metrics.bounds.height(),
                        density = activity.resources.displayMetrics.density,
                    ),
                    info.toFoldFeatureInputs(),
                )
            }

    private fun WindowLayoutInfo.toFoldFeatureInputs(): List<FoldFeatureInput> =
        displayFeatures.filterIsInstance<FoldingFeature>().map { feature ->
            FoldFeatureInput(
                left = feature.bounds.left,
                top = feature.bounds.top,
                right = feature.bounds.right,
                bottom = feature.bounds.bottom,
                axis = when (feature.orientation) {
                    FoldingFeature.Orientation.VERTICAL -> "vertical"
                    else -> "horizontal"
                },
                state = when (feature.state) {
                    FoldingFeature.State.HALF_OPENED -> "halfOpened"
                    else -> "flat"
                },
                occlusion = when (feature.occlusionType) {
                    FoldingFeature.OcclusionType.FULL -> "full"
                    else -> "none"
                },
                isSeparating = feature.isSeparating,
            )
        }
}
