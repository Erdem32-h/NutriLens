package com.nutrilensapp.android

import android.content.Context
import android.widget.RemoteViews

/**
 * Style E — "İnce şerit" (4×1): calorie ring with %, today's kcal, water and
 * meal count, plus the two quick actions.
 */
class NutriLensStripWidgetProvider : BaseNutriLensWidgetProvider() {
    override val layoutRes = R.layout.nutrilens_strip_widget

    override fun bind(context: Context, views: RemoteViews, s: WidgetSnapshot) {
        views.setProgressBar(R.id.widget_ring, 100, s.kcalPct, false)
        views.setTextViewText(R.id.widget_ring_pct, "%${s.kcalPct}")
        views.setTextViewText(R.id.widget_kcal, NutriLensWidgetData.formatKcal(s.kcal))
        views.setTextViewText(
            R.id.widget_water_status,
            "Su ${s.waterGlasses}/${s.waterGoal} · ${s.mealCount} öğün"
        )
    }
}
