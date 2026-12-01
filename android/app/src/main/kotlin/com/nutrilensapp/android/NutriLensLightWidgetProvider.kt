package com.nutrilensapp.android

import android.content.Context
import android.widget.RemoteViews

/**
 * Style C — "Açık nane": the classic card in a light mint palette; its colours
 * come from values/ vs values-night/, so it turns into style A in dark mode.
 */
class NutriLensLightWidgetProvider : BaseNutriLensWidgetProvider() {
    override val layoutRes = R.layout.nutrilens_light_widget
    override fun bind(context: Context, views: RemoteViews, s: WidgetSnapshot) =
        bindClassic(views, s)
}
