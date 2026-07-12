package dev.foldable_adaptive.android

import kotlinx.coroutines.flow.Flow

internal interface WindowSource {
    suspend fun currentSnapshot(): Map<String, Any?>
    fun events(): Flow<Map<String, Any?>>
}
