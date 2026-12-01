package com.nutrilensapp.android

import android.content.Context
import android.widget.RemoteViews

/**
 * Style B — "Lens halkası": the app icon's gauge ring as today's calorie
 * progress against the user's target, macro shares below, one Tara button.
 */
class NutriLensRingWidgetProvider : BaseNutriLensWidgetProvider() {
    override val layoutRes = R.layout.nutrilens_ring_widget
    override val hasWaterButton = false

    override fun bind(context: Context, views: RemoteViews, s: WidgetSnapshot) {
        views.setProgressBar(R.id.widget_ring, 100, s.kcalPct, false)
        views.setTextViewText(R.id.widget_kcal, NutriLensWidgetData.formatKcal(s.kcal))
        views.setTextViewText(
            R.id.widget_kcal_target,
            "/ ${NutriLensWidgetData.formatKcal(s.kcalTarget)} kcal"
        )
        views.setTextViewText(R.id.widget_protein_label, "P %${s.proteinPct}")
        views.setTextViewText(R.id.widget_carb_label, "K %${s.carbPct}")
        views.setTextViewText(R.id.widget_water_status, "Su ${s.waterGlasses}")
    }
}
