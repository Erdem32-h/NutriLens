package com.nutrilensapp.android

import android.content.Context
import android.widget.RemoteViews

/**
 * Style A — "Gece ormanı": the classic card (kcal, water + macro bars, Tara /
 * +1 Su). The class name is load-bearing: widgets users already placed are
 * bound to it, and Flutter targets it by name.
 */
class NutriLensHomeWidgetProvider : BaseNutriLensWidgetProvider() {
    override val layoutRes = R.layout.nutrilens_home_widget
    override fun bind(context: Context, views: RemoteViews, s: WidgetSnapshot) =
        bindClassic(views, s)
}
