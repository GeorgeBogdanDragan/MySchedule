package ro.myschedule.myschedule

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Date
import java.util.Locale

private data class WidgetOccurrence(
    val subject: String,
    val type: String,
    val group: String,
    val room: String,
    val moved: Boolean,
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
    private val ro = Locale("ro", "RO")

    fun render(context: Context, widgetData: SharedPreferences, layoutId: Int, isMedium: Boolean): RemoteViews {
        val views = RemoteViews(context.packageName, layoutId)
        val occurrences = parse(widgetData.getString("myschedule_occurrences", "[]"))
        val now = System.currentTimeMillis()
        val upcoming = occurrences.filter { it.endEpoch > now }
        val current = upcoming.firstOrNull()
        val next = upcoming.getOrNull(1)
        val semesterDay = parseSemesterDays(widgetData.getString("myschedule_semester_days", "[]"))
            .firstOrNull { now >= it.startEpoch && now < it.endEpoch }

        views.setOnClickPendingIntent(
            R.id.widget_root,
            HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java, Uri.parse("myschedule://today")),
        )

        if (isMedium) {
            views.setTextViewText(
                R.id.widget_badge,
                if (semesterDay != null) "Săpt. ${semesterDay.week} · ${semesterDay.parity}" else "MySchedule",
            )
        }

        if (current == null) {
            views.setTextViewText(R.id.widget_label, "LIBER")
            views.setTextViewText(R.id.widget_subject, widgetData.getString("myschedule_empty_text", "Nicio oră programată"))
            views.setTextViewText(R.id.widget_room, "Deschide MySchedule")
            if (isMedium) {
                views.setTextViewText(R.id.widget_meta, "")
                views.setViewVisibility(R.id.widget_next, View.GONE)
            } else {
                views.setTextViewText(R.id.widget_time, "—")
            }
            return views
        }

        val running = current.startEpoch <= now
        val t = SimpleDateFormat("HH:mm", ro)
        val start = t.format(Date(current.startEpoch))
        val end = t.format(Date(current.endEpoch))
        val whenText = if (running) "ACUM" else "URMEAZĂ · " + dayLabel(current.startEpoch, now)

        views.setTextViewText(R.id.widget_subject, current.subject)
        views.setTextViewText(R.id.widget_room, if (current.room.isBlank()) current.type else current.room)

        if (isMedium) {
            views.setTextViewText(R.id.widget_label, "$whenText · $start–$end")
            val meta = listOf(current.type, current.group).filter { it.isNotBlank() }.joinToString(" · ") +
                if (current.moved) " · mutată" else ""
            views.setTextViewText(R.id.widget_meta, meta)
            if (next != null) {
                val nextDay = if (sameDay(next.startEpoch, current.startEpoch)) "" else dayLabel(next.startEpoch, now).lowercase(ro) + " "
                val nextText = "Apoi $nextDay${t.format(Date(next.startEpoch))} · ${next.subject}" +
                    if (next.room.isBlank()) "" else " · ${next.room}"
                views.setTextViewText(R.id.widget_next, nextText)
                views.setViewVisibility(R.id.widget_next, View.VISIBLE)
            } else {
                views.setViewVisibility(R.id.widget_next, View.GONE)
            }
        } else {
            views.setTextViewText(R.id.widget_label, if (running) "ACUM · PÂNĂ LA $end" else whenText)
            views.setTextViewText(R.id.widget_time, start)
        }
        return views
    }

    /** Programează o reîmprospătare când se termină sau începe ora afișată. */
    fun scheduleRefresh(context: Context, widgetData: SharedPreferences) {
        val now = System.currentTimeMillis()
        val occ = parse(widgetData.getString("myschedule_occurrences", "[]")).filter { it.endEpoch > now }
        val first = occ.firstOrNull() ?: return
        val at = (if (first.startEpoch > now) first.startEpoch else first.endEpoch) + 30_000L
        val alarm = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        for (cls in listOf(MyScheduleSmallWidgetProvider::class.java, MyScheduleMediumWidgetProvider::class.java)) {
            val ids = AppWidgetManager.getInstance(context).getAppWidgetIds(ComponentName(context, cls))
            if (ids.isEmpty()) continue
            val intent = Intent(context, cls).apply {
                action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
                putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
            }
            val pi = PendingIntent.getBroadcast(
                context, cls.name.hashCode(), intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            alarm.set(AlarmManager.RTC, at, pi)
        }
    }

    private fun sameDay(a: Long, b: Long): Boolean {
        val x = Calendar.getInstance().apply { timeInMillis = a }
        val y = Calendar.getInstance().apply { timeInMillis = b }
        return x.get(Calendar.YEAR) == y.get(Calendar.YEAR) && x.get(Calendar.DAY_OF_YEAR) == y.get(Calendar.DAY_OF_YEAR)
    }

    private fun dayLabel(epoch: Long, now: Long): String {
        if (sameDay(epoch, now)) return "AZI"
        if (sameDay(epoch, now + 24L * 3600 * 1000)) return "MÂINE"
        return SimpleDateFormat("EEE d MMM", ro).format(Date(epoch)).uppercase(ro)
    }

    private fun parse(raw: String?): List<WidgetOccurrence> = try {
        val array = JSONArray(raw ?: "[]")
        buildList {
            for (i in 0 until array.length()) {
                val item = array.getJSONObject(i)
                add(
                    WidgetOccurrence(
                        subject = item.optString("subject", "Oră"),
                        type = item.optString("type", ""),
                        group = item.optString("group", ""),
                        room = item.optString("room", ""),
                        moved = item.optBoolean("moved", false),
                        startEpoch = item.optLong("startEpoch", 0L),
                        endEpoch = item.optLong("endEpoch", 0L),
                    )
                )
            }
        }.sortedBy { it.startEpoch }
    } catch (_: Exception) {
        emptyList()
    }

    private fun parseSemesterDays(raw: String?): List<WidgetSemesterDay> = try {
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

class MyScheduleSmallWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        appWidgetIds.forEach { id ->
            val views = try {
                MyScheduleWidgetRenderer.render(context, widgetData, R.layout.myschedule_widget_small, false)
            } catch (e: Exception) {
                android.util.Log.e("MySchedule", "widget", e)
                RemoteViews(context.packageName, R.layout.myschedule_widget_small)
            }
            appWidgetManager.updateAppWidget(id, views)
        }
        try { MyScheduleWidgetRenderer.scheduleRefresh(context, widgetData) } catch (_: Exception) {}
    }
}

class MyScheduleMediumWidgetProvider : HomeWidgetProvider() {
    override fun onUpdate(context: Context, appWidgetManager: AppWidgetManager, appWidgetIds: IntArray, widgetData: SharedPreferences) {
        appWidgetIds.forEach { id ->
            val views = try {
                MyScheduleWidgetRenderer.render(context, widgetData, R.layout.myschedule_widget_medium, true)
            } catch (e: Exception) {
                android.util.Log.e("MySchedule", "widget", e)
                RemoteViews(context.packageName, R.layout.myschedule_widget_medium)
            }
            appWidgetManager.updateAppWidget(id, views)
        }
        try { MyScheduleWidgetRenderer.scheduleRefresh(context, widgetData) } catch (_: Exception) {}
    }
}
