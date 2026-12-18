package com.example.my_diary

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetProvider
import java.text.SimpleDateFormat
import java.util.Locale
import java.util.TimeZone

/**
 * Widget "Jadwal Sholat Berikutnya".
 *
 * Dart menyimpan jadwal shalat hari ini/besok (epoch millis) lewat paket
 * `home_widget`; widget memilih waktu berikutnya sendiri saat digambar ulang
 * (tiap 30 menit atau saat alarm widget berbunyi), lalu mengisi RemoteViews
 * dari layout widget_prayer.xml.
 */
class PrayerWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val now = System.currentTimeMillis()
        val zoneId = widgetData.getString("tz_id", "Asia/Jakarta") ?: "Asia/Jakarta"
        val zone = TimeZone.getTimeZone(zoneId)

        val fajr = widgetData.getLong("today_fajr", 0L)
        val dhuhr = widgetData.getLong("today_dhuhr", 0L)
        val asr = widgetData.getLong("today_asr", 0L)
        val maghrib = widgetData.getLong("today_maghrib", 0L)
        val isha = widgetData.getLong("today_isha", 0L)
        val tomorrowFajr = widgetData.getLong("tomorrow_fajr", 0L)
        val isFriday = widgetData.getBoolean("is_friday", false)

        val hasSchedule = fajr > 0L && tomorrowFajr > 0L
        var label: String
        var timeText: String
        var countdown: String

        if (hasSchedule) {
            val candidates = listOf(
                "Subuh" to fajr,
                "Dzuhur" to dhuhr,
                "Ashar" to asr,
                "Maghrib" to maghrib,
                "Isya" to isha,
                "Subuh" to tomorrowFajr,
            )
            val next = candidates.firstOrNull { it.second > now }
                ?: ("Subuh" to tomorrowFajr)
            label = if (next.first == "Dzuhur" && isFriday && next.second == dhuhr) {
                "Jumat"
            } else {
                next.first
            }
            val timeFmt = SimpleDateFormat("HH:mm", Locale("id", "ID")).apply { timeZone = zone }
            val dateFmt = SimpleDateFormat("EEEE, d MMM yyyy", Locale("id", "ID")).apply { timeZone = zone }
            timeText = "${timeFmt.format(next.second)} • ${dateFmt.format(next.second)}"
            val diffMin = (next.second - now) / 60000L
            countdown = when {
                diffMin >= 60 -> "dalam ${diffMin / 60} jam ${diffMin % 60} menit"
                diffMin > 0 -> "dalam $diffMin menit"
                else -> ""
            }
        } else {
            label = widgetData.getString("next_name", "—") ?: "—"
            timeText = widgetData.getString("next_time", "—") ?: "—"
            countdown = widgetData.getString("countdown", "") ?: ""
        }

        appWidgetIds.forEach { widgetId ->
            val views = RemoteViews(context.packageName, R.layout.widget_prayer).apply {
                setTextViewText(R.id.widget_next_name, label)
                setTextViewText(R.id.widget_next_time, timeText)
                setTextViewText(R.id.widget_countdown, countdown)
                val open = PendingIntent.getActivity(
                    context,
                    widgetId,
                    Intent(context, MainActivity::class.java),
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
                )
                setOnClickPendingIntent(R.id.widget_root, open)
            }
            appWidgetManager.updateAppWidget(widgetId, views)
        }
    }
}
