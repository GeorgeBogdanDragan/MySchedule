package ro.myschedule.myschedule

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.math.ceil

private data class WidgetOccurrence(
    val subject: String,
    val specialization: String,
    val studyYear: String,
    val room: String,
    val startEpoch: Long,
    val endEpoch: Long,
)

private data class WidgetSemesterDay(
    val startEpoch: Long,
    val endEpoch: Long,
    val week: Int,
    val parity: String,
)

private object MyScheduleWidgetRenderer {
    fun render(
        context: Context,
        widgetData: SharedPreferences,
        layoutId: Int,
        isMedium: Boolean,
    ): RemoteViews {
        val views = RemoteViews(context.packageName, layoutId)
        val occurrences = parse(widgetData.getString("myschedule_occurrences", "[]"))
        val now = System.currentTimeMillis()
        val current = occurrences.firstOrNull { it.endEpoch > now }
        val semesterDay = parseSemesterDays(
            widgetData.getString("myschedule_semester_days", "[]"),
        ).firstOrNull { now >= it.startEpoch && now < it.endEpoch }

        val launchIntent = HomeWidgetLaunchIntent.getActivity(
            context,
            MainActivity::class.java,
            Uri.parse("myschedule://today"),
        )
        views.setOnClickPendingIntent(R.id.widget_root, launchIntent)

        if (isMedium) {
            views.setTextViewText(R.id.widget_week, semesterDay?.week?.toString() ?: "—")
            views.setTextViewText(R.id.widget_parity, semesterDay?.parity ?: "")
        }

        if (current == null) {
            views.setTextViewText(R.id.widget_time, "Liber")
            views.setTextViewText(R.id.widget_subject, widgetData.getString("myschedule_empty_text", "Nicio oră programată"))
            views.setTextViewText(R.id.widget_room, "Deschide MySchedule")
            views.setTextViewText(R.id.widget_countdown, "")
            if (isMedium) {
                views.setTextViewText(R.id.widget_meta, "")
                views.setViewVisibility(R.id.widget_meta, View.GONE)
            }
            return views
        }

        val timeFormat = SimpleDateFormat("HH:mm", Locale("ro", "RO"))
        val startText = timeFormat.format(Date(current.startEpoch))
        val endText = timeFormat.format(Date(current.endEpoch))
        val inProgress = current.startEpoch <= now
        val minutesUntil = ceil((current.startEpoch - now) / 60000.0).toInt().coerceAtLeast(0)

        views.setTextViewText(R.id.widget_time, if (isMedium) "$startText – $endText" else startText)
        views.setTextViewText(R.id.widget_subject, current.subject)
        views.setTextViewText(R.id.widget_room, "📍 ${current.room}")
        views.setTextViewText(
            R.id.widget_countdown,
            if (inProgress) "În desfășurare" else if (minutesUntil < 60) "Începe în $minutesUntil min" else relativeDay(current.startEpoch),
        )

        if (isMedium) {
            val meta = listOf(current.specialization, current.studyYear)
                .filter { it.isNotBlank() }
                .joinToString("  •  ")
            views.setTextViewText(R.id.widget_meta, meta)
            views.setViewVisibility(R.id.widget_meta, if (meta.isBlank()) View.GONE else View.VISIBLE)
        }
        return views
    }

    private fun parse(raw: String?): List<WidgetOccurrence> {
        return try {
            val array = JSONArray(raw ?: "[]")
            buildList {
                for (i in 0 until array.length()) {
                    val item = array.getJSONObject(i)
                    add(
                        WidgetOccurrence(
                            subject = item.optString("subject", "Oră"),
                            specialization = item.optString("specialization", ""),
                            studyYear = item.optString("studyYear", ""),
                            room = item.optString("room", "—"),
                            startEpoch = item.optLong("startEpoch", 0L),
                            endEpoch = item.optLong("endEpoch", 0L),
                        )
                    )
                }
            }.sortedBy { it.startEpoch }
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun parseSemesterDays(raw: String?): List<WidgetSemesterDay> {
        return try {
            val array = JSONArray(raw ?: "[]")
            buildList {
                for (i in 0 until array.length()) {
                    val item = array.getJSONObject(i)
                    add(
                        WidgetSemesterDay(
                            startEpoch = item.optLong("startEpoch", 0L),
                            endEpoch = item.optLong("endEpoch", 0L),
                            week = item.optInt("week", 0),
                            parity = item.optString("parity", ""),
                        )
                    )
                }
            }
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun relativeDay(startEpoch: Long): String {
        val day = SimpleDateFormat("EEEE, HH:mm", Locale("ro", "RO")).format(Date(startEpoch))
        return day.replaceFirstChar { if (it.isLowerCase()) it.titlecase(Locale("ro", "RO")) else it.toString() }
    }
}

class MyScheduleSmallWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            appWidgetManager.updateAppWidget(
                widgetId,
                MyScheduleWidgetRenderer.render(context, widgetData, R.layout.myschedule_widget_small, false),
            )
        }
    }
}

class MyScheduleMediumWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { widgetId ->
            appWidgetManager.updateAppWidget(
                widgetId,
                MyScheduleWidgetRenderer.render(context, widgetData, R.layout.myschedule_widget_medium, true),
            )
        }
    }
}
