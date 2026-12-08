package com.nutrilensapp.android

import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.util.Log
import es.antonborri.home_widget.HomeWidgetPlugin
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Today's numbers as the Flutter side last wrote them (see HomeWidgetService). */
internal data class WidgetSnapshot(
    val kcal: Int = 0,
    val kcalTarget: Int = NutriLensWidgetData.DEFAULT_KCAL_TARGET,
    val mealCount: Int = 0,
    val proteinPct: Int = 0,
    val carbPct: Int = 0,
    val fatPct: Int = 0,
    val waterGlasses: Int = 0,
    val waterGoal: Int = NutriLensWidgetData.DEFAULT_WATER_GOAL,
) {
    val waterPct: Int get() = ((waterGlasses * 100) / waterGoal).coerceIn(0, 100)
    val kcalPct: Int get() = ((kcal * 100) / kcalTarget).coerceIn(0, 100)
}

/**
 * Shared storage + formatting for every NutriLens home-screen widget style.
 * All styles read the same keys, so one Flutter refresh or one "+1 Su" tap
 * keeps them in step.
 */
internal object NutriLensWidgetData {
    private const val TAG = "NutriLensWidget"
    const val DEFAULT_KCAL_TARGET = 2000
    const val DEFAULT_WATER_GOAL = 10

    private const val KEY_KCAL = "today_kcal"
    private const val KEY_KCAL_TARGET = "today_kcal_target"
    private const val KEY_MEAL_COUNT = "today_meal_count"
    private const val KEY_PROTEIN = "today_protein_pct"
    private const val KEY_CARB = "today_carb_pct"
    private const val KEY_FAT = "today_fat_pct"
    private const val KEY_LAST_UPDATE = "last_update_iso"
    private const val KEY_WATER_GLASSES = "today_water_glasses"
    private const val KEY_WATER_GOAL = "today_water_goal"
    private const val KEY_WATER_DAY = "today_water_day"
    private const val KEY_PENDING_WATER_QUEUE = "pending_water_queue"

    /** Every widget style; a data change must redraw all of them. */
    private val providers: List<Class<out BaseNutriLensWidgetProvider>> = listOf(
        NutriLensHomeWidgetProvider::class.java,
        NutriLensRingWidgetProvider::class.java,
        NutriLensLightWidgetProvider::class.java,
        NutriLensStripWidgetProvider::class.java,
    )

    fun read(context: Context): WidgetSnapshot {
        return try {
            val prefs = HomeWidgetPlugin.getData(context)
            val storedDay = prefs.getString(KEY_WATER_DAY, null)
            val water = if (storedDay == null || storedDay == todayDayKey()) {
                prefs.getInt(KEY_WATER_GLASSES, 0)
            } else {
                0
            }
            // Meal numbers from an earlier day read as 0. Not KEY_WATER_DAY:
            // a "+1 Su" tap moves that to today while the meals are still old.
            val mealsAreToday = prefs.getString(KEY_LAST_UPDATE, null)
                ?.startsWith(todayDayKey()) == true
            fun mealInt(key: String) = if (mealsAreToday) prefs.getInt(key, 0) else 0
            WidgetSnapshot(
                kcal = mealInt(KEY_KCAL),
                kcalTarget = prefs.getInt(KEY_KCAL_TARGET, 0)
                    .takeIf { it > 0 } ?: DEFAULT_KCAL_TARGET,
                mealCount = mealInt(KEY_MEAL_COUNT),
                proteinPct = mealInt(KEY_PROTEIN),
                carbPct = mealInt(KEY_CARB),
                fatPct = mealInt(KEY_FAT),
                waterGlasses = water,
                waterGoal = prefs.getInt(KEY_WATER_GOAL, 0)
                    .takeIf { it > 0 } ?: DEFAULT_WATER_GOAL,
            )
        } catch (t: Throwable) {
            Log.e(TAG, "Failed reading widget data, falling back to zeros", t)
            WidgetSnapshot()
        }
    }

    /**
     * Background "+1 Su": bumps today's count and queues the delta for Flutter
     * to flush into Drift on next launch/resume, without opening the app.
     */
    fun addWater(context: Context) {
        try {
            val prefs = HomeWidgetPlugin.getData(context)
            val todayKey = todayDayKey()
            val storedDay = prefs.getString(KEY_WATER_DAY, null)
            val current = if (storedDay == null || storedDay == todayKey) {
                prefs.getInt(KEY_WATER_GLASSES, 0)
            } else {
                0
            }
            val pendingRaw = prefs.getString(KEY_PENDING_WATER_QUEUE, "") ?: ""
            prefs.edit()
                .putInt(KEY_WATER_GLASSES, current + 1)
                .putString(KEY_WATER_DAY, todayKey)
                .putString(KEY_PENDING_WATER_QUEUE, incrementPendingQueue(pendingRaw, todayKey))
                .commit()
        } catch (t: Throwable) {
            Log.e(TAG, "Failed handling background +1 water tap", t)
        }
    }

    /** Redraws every placed widget of every style. */
    fun refreshAll(context: Context) {
        val manager = AppWidgetManager.getInstance(context)
        for (cls in providers) {
            try {
                val ids = manager.getAppWidgetIds(ComponentName(context, cls))
                if (ids.isEmpty()) continue
                val provider = cls.getDeclaredConstructor().newInstance()
                provider.onUpdate(context, manager, ids)
            } catch (t: Throwable) {
                Log.e(TAG, "Failed refreshing ${cls.simpleName}", t)
            }
        }
    }

    fun todayDayKey(): String = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())

    /** 1240 → "1.240" (Turkish thousands separator). */
    fun formatKcal(kcal: Int): String {
        if (kcal < 1000) return kcal.toString()
        return "${kcal / 1000}.${(kcal % 1000).toString().padStart(3, '0')}"
    }

    private fun incrementPendingQueue(raw: String, dayKey: String): String {
        val map = linkedMapOf<String, Int>()
        if (raw.isNotBlank()) {
            for (entry in raw.split(",")) {
                val parts = entry.trim().split(":")
                if (parts.size != 2) continue
                val d = parts[0].trim()
                val c = parts[1].trim().toIntOrNull() ?: continue
                if (d.isNotEmpty() && c > 0) map[d] = (map[d] ?: 0) + c
            }
        }
        map[dayKey] = (map[dayKey] ?: 0) + 1
        return map.entries.sortedBy { it.key }.joinToString(",") { "${it.key}:${it.value}" }
    }
}
