package com.nutrilensapp.android

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.util.Log
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent

/**
 * Shared behaviour of every NutriLens widget style.
 *
 * Tap behavior:
 * - The widget body and "Tara" open the app (`nutrilens://widget/scan`).
 * - "+1 Su" (styles that have it) fires an explicit broadcast handled in
 *   [onReceive] — the count goes up in place, WITHOUT opening the app.
 *
 * Every exception is swallowed and logged — a single crash here makes Android
 * show "Can't load widget" until the user removes and re-adds the widget.
 */
abstract class BaseNutriLensWidgetProvider : AppWidgetProvider() {

    protected abstract val layoutRes: Int

    /** Only styles whose layout contains `widget_water_button` set this. */
    protected open val hasWaterButton: Boolean = true

    internal abstract fun bind(context: Context, views: RemoteViews, s: WidgetSnapshot)

    override fun onReceive(context: Context, intent: Intent) {
        super.onReceive(context, intent)
        if (intent.action == ACTION_ADD_WATER) {
            NutriLensWidgetData.addWater(context)
            NutriLensWidgetData.refreshAll(context)
        }
    }

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        val snapshot = NutriLensWidgetData.read(context)
        for (widgetId in appWidgetIds) {
            try {
                val views = RemoteViews(context.packageName, layoutRes)
                bind(context, views, snapshot)
                val scan = scanIntent(context)
                views.setOnClickPendingIntent(R.id.widget_root, scan)
                views.setOnClickPendingIntent(R.id.widget_scan_button, scan)
                if (hasWaterButton) {
                    views.setOnClickPendingIntent(R.id.widget_water_button, waterIntent(context))
                }
                appWidgetManager.updateAppWidget(widgetId, views)
            } catch (t: Throwable) {
                Log.e(TAG, "Failed to bind ${javaClass.simpleName} id=$widgetId", t)
            }
        }
    }

    // Built directly instead of via HomeWidgetLaunchIntent, whose
    // ActivityOptions.pendingIntentBackgroundActivityStartMode throws
    // IllegalArgumentException on Android 16/17+.
    private fun scanIntent(context: Context): PendingIntent {
        val launch = Intent(context, MainActivity::class.java).apply {
            action = HomeWidgetLaunchIntent.HOME_WIDGET_LAUNCH_ACTION
            data = Uri.parse("nutrilens://widget/scan")
        }
        return PendingIntent.getActivity(
            context,
            REQUEST_CODE_SCAN,
            launch,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    private fun waterIntent(context: Context): PendingIntent {
        val broadcast = Intent(context, javaClass).apply { action = ACTION_ADD_WATER }
        return PendingIntent.getBroadcast(
            context,
            REQUEST_CODE_ADD_WATER,
            broadcast,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
    }

    companion object {
        private const val TAG = "NutriLensWidget"
        const val ACTION_ADD_WATER = "com.nutrilensapp.android.ACTION_ADD_WATER"
        private const val REQUEST_CODE_SCAN = 4101
        private const val REQUEST_CODE_ADD_WATER = 4102

        /** Binds the classic card layout (styles A and C share its ids). */
        internal fun bindClassic(views: RemoteViews, s: WidgetSnapshot) {
            views.setTextViewText(R.id.widget_kcal, NutriLensWidgetData.formatKcal(s.kcal))
            views.setTextViewText(R.id.widget_meal_count, "${s.mealCount} öğün")
            views.setTextViewText(R.id.widget_water_status, "💧 ${s.waterGlasses}/${s.waterGoal}")
            views.setProgressBar(R.id.widget_water_bar, 100, s.waterPct, false)
            views.setTextViewText(R.id.widget_protein_label, "P %${s.proteinPct}")
            views.setProgressBar(R.id.widget_protein_bar, 100, s.proteinPct, false)
            views.setTextViewText(R.id.widget_carb_label, "K %${s.carbPct}")
            views.setProgressBar(R.id.widget_carb_bar, 100, s.carbPct, false)
            views.setTextViewText(R.id.widget_fat_label, "Y %${s.fatPct}")
            views.setProgressBar(R.id.widget_fat_bar, 100, s.fatPct, false)
        }
    }
}
