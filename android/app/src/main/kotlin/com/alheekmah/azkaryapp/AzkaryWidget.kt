package com.alheekmah.azkaryapp

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.content.res.Configuration
import android.graphics.Bitmap
import android.graphics.drawable.Icon
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider

/** ما يعرضه الودجت الآن / What a widget shows now */
class WidgetContent(
    val colors: String?,
    val url: String?,
    val description: String,
    val paint: WidgetPainter.() -> Bitmap,
)

/** المشترك بين الودجتين: المقاسات والألوان واللمس / Sizes, colours and taps */
abstract class AzkaryWidget : HomeWidgetProvider() {
    /** المقاس المعتاد بوحدة dp إن لم يذكره النظام / Used if the system gives none */
    protected abstract val defaultSize: Pair<Int, Int>

    protected abstract fun content(plan: WidgetPlan, now: Long): WidgetContent?

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val now = System.currentTimeMillis()
        val plan = WidgetPlan.load(widgetData)
        plan?.nextChange(now)?.let { updateAt(it, context, appWidgetManager) }
        val content = plan?.let { content(it, now) }
            ?: context.getString(R.string.widget_open_app).let { message ->
                WidgetContent(null, null, message) { message(message) }
            }
        val isRtl = plan?.isRtl
            ?: (context.resources.configuration.layoutDirection ==
                android.view.View.LAYOUT_DIRECTION_RTL)
        for (id in appWidgetIds) {
            val options = appWidgetManager.getAppWidgetOptions(id)
            fun size(key: String, default: Int) =
                options.getInt(key).takeIf { it > 0 } ?: default
            val (width, height) = defaultSize
            val portrait = views(
                context, content, isRtl,
                size(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, width),
                size(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, height),
            )
            val landscape = views(
                context, content, isRtl,
                size(AppWidgetManager.OPTION_APPWIDGET_MAX_WIDTH, width),
                size(AppWidgetManager.OPTION_APPWIDGET_MIN_HEIGHT, height),
            )
            appWidgetManager.updateAppWidget(id, RemoteViews(landscape, portrait))
        }
    }

    /**
     * يتبدل مع أقسام اليوم والتطبيق مغلق، ولا يوقظ الجهاز لذلك. ويعيد النظام
     * التحديث بعد التشغيل فيُضبط المنبّه من جديد
     * Changes through the day while the app is closed, without waking the
     * device. The system updates widgets after a restart, which sets this again
     */
    private fun updateAt(time: Long, context: Context, manager: AppWidgetManager) {
        val ids = manager.getAppWidgetIds(ComponentName(context, javaClass))
        if (ids.isEmpty()) return
        val update = Intent(context, javaClass)
            .setAction(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
            .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
        val alarms = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        // عشر دقائق أقصر مهلة بلا إذن المنبهات الدقيقة
        // Ten minutes is the shortest window without the exact alarm permission
        alarms.setWindow(
            AlarmManager.RTC, time, 10 * 60 * 1000L,
            PendingIntent.getBroadcast(
                context, 0, update,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            ),
        )
    }

    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        onUpdate(
            context, appWidgetManager, intArrayOf(appWidgetId), HomeWidgetPlugin.getData(context)
        )
    }

    private fun views(
        context: Context, content: WidgetContent, isRtl: Boolean, width: Int, height: Int,
    ) = RemoteViews(context.packageName, R.layout.widget_image).apply {
        fun draw(palette: Palette) = content.paint(
            WidgetPainter(context, width.toFloat(), height.toFloat(), palette, isRtl)
        )
        val palette = Palette.named(content.colors)
        when {
            palette != null -> setImageViewBitmap(R.id.widget_image, draw(palette))
            // يبدّل النظام بينهما بنفسه / The system switches between them itself
            Build.VERSION.SDK_INT >= 31 -> setIcon(
                R.id.widget_image, "setImageIcon",
                Icon.createWithBitmap(draw(Palette.DAY)),
                Icon.createWithBitmap(draw(Palette.NIGHT)),
            )
            else -> {
                val isNight = context.resources.configuration.uiMode and
                    Configuration.UI_MODE_NIGHT_MASK == Configuration.UI_MODE_NIGHT_YES
                setImageViewBitmap(
                    R.id.widget_image, draw(if (isNight) Palette.NIGHT else Palette.DAY)
                )
            }
        }
        setContentDescription(R.id.widget_image, content.description)
        setOnClickPendingIntent(
            R.id.widget_image,
            HomeWidgetLaunchIntent.getActivity(
                context, MainActivity::class.java, content.url?.let(Uri::parse)
            ),
        )
    }
}

class WirdNowWidget : AzkaryWidget() {
    override val defaultSize = 158 to 158

    override fun content(plan: WidgetPlan, now: Long): WidgetContent? {
        val wird = plan.wird(now) ?: return null
        val description = "${plan.label}، ${wird.getString("title")}، ${wird.getString("count")}"
        return WidgetContent(wird.getString("colors"), wird.getString("url"), description) {
            wird(wird, plan.label)
        }
    }
}

class DailyDhikrWidget : AzkaryWidget() {
    override val defaultSize = 338 to 158

    override fun content(plan: WidgetPlan, now: Long): WidgetContent? {
        val dhikr = plan.dhikr(now) ?: return null
        val description = "${dhikr.getString("place")}\n${dhikr.getString("text")}"
        val colors = plan.wird(now)?.getString("colors")
        return WidgetContent(colors, dhikr.getString("url"), description) { dhikr(dhikr) }
    }
}
