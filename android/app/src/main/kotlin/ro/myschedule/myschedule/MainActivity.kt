package ro.myschedule.myschedule

import android.Manifest
import android.content.ContentUris
import android.content.ContentValues
import android.content.Intent
import android.content.pm.PackageManager
import android.provider.CalendarContract
import java.util.TimeZone
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.net.HttpURLConnection
import java.net.URL

class MainActivity : FlutterActivity() {
    private var pendingPermission: MethodChannel.Result? = null
    private val calendarRequest = 4711

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ro.myschedule/calendar")
            .setMethodCallHandler { call, result ->
                try {
                    when (call.method) {
                        "hasPermission" -> result.success(hasCalendarPermission())
                        "requestPermission" -> {
                            if (hasCalendarPermission()) result.success(true)
                            else {
                                pendingPermission = result
                                requestPermissions(
                                    arrayOf(Manifest.permission.READ_CALENDAR, Manifest.permission.WRITE_CALENDAR),
                                    calendarRequest,
                                )
                            }
                        }
                        "calendars" -> result.success(listCalendars())
                        "events" -> {
                            val start = (call.argument<Number>("start") ?: 0).toLong()
                            val end = (call.argument<Number>("end") ?: 0).toLong()
                            val ids = call.argument<List<String>>("ids") ?: emptyList()
                            result.success(listEvents(start, end, ids))
                        }
                        "export" -> {
                            val calId = call.argument<String>("calendarId")!!.toLong()
                            val events = call.argument<List<Map<String, Any?>>>("events") ?: emptyList()
                            val main = Handler(Looper.getMainLooper())
                            Thread {
                                try {
                                    val n = exportEvents(calId, events)
                                    main.post { result.success(n) }
                                } catch (e: Exception) {
                                    main.post { result.error("export", e.message, null) }
                                }
                            }.start()
                        }
                        "clear" -> {
                            val calId = call.argument<String>("calendarId")!!.toLong()
                            result.success(clearExported(calId, 0L))
                        }
                        else -> result.notImplemented()
                    }
                } catch (e: Exception) {
                    result.error("calendar", e.message, null)
                }
            }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "ro.myschedule/update")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "versionCode" -> result.success(currentVersionCode())
                    "install" -> {
                        val url = call.argument<String>("url")
                        if (url == null) result.error("args", "Lipsește adresa", null)
                        else downloadAndInstall(url, result)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun currentVersionCode(): Int {
        val info = packageManager.getPackageInfo(packageName, 0)
        return if (Build.VERSION.SDK_INT >= 28) info.longVersionCode.toInt()
        else @Suppress("DEPRECATION") info.versionCode
    }

    private fun downloadAndInstall(url: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= 26 && !packageManager.canRequestPackageInstalls()) {
            startActivity(
                Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES, Uri.parse("package:$packageName"))
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            )
            result.success("permission")
            return
        }
        val main = Handler(Looper.getMainLooper())
        Thread {
            try {
                val dir = File(cacheDir, "updates").apply { mkdirs() }
                val apk = File(dir, "myschedule.apk")
                var link = url
                var conn: HttpURLConnection
                var hops = 0
                while (true) {
                    conn = URL(link).openConnection() as HttpURLConnection
                    conn.instanceFollowRedirects = true
                    conn.connectTimeout = 20000
                    conn.readTimeout = 60000
                    val code = conn.responseCode
                    if (code in 300..399 && hops < 5) {
                        link = conn.getHeaderField("Location")
                        conn.disconnect()
                        hops++
                        continue
                    }
                    if (code != 200) throw Exception("Descărcarea a eșuat ($code)")
                    break
                }
                conn.inputStream.use { input -> apk.outputStream().use { input.copyTo(it) } }
                conn.disconnect()
                main.post {
                    val uri = FileProvider.getUriForFile(this, "$packageName.updates", apk)
                    val intent = Intent(Intent.ACTION_VIEW)
                        .setDataAndType(uri, "application/vnd.android.package-archive")
                        .addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION or Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(intent)
                    result.success("ok")
                }
            } catch (e: Exception) {
                main.post { result.success(e.message ?: "Eroare la descărcare") }
            }
        }.start()
    }

    private fun hasCalendarPermission(): Boolean =
        checkSelfPermission(Manifest.permission.READ_CALENDAR) == PackageManager.PERMISSION_GRANTED &&
            checkSelfPermission(Manifest.permission.WRITE_CALENDAR) == PackageManager.PERMISSION_GRANTED

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == calendarRequest) {
            pendingPermission?.success(hasCalendarPermission())
            pendingPermission = null
        }
    }

    private fun listCalendars(): List<Map<String, Any?>> {
        val out = mutableListOf<Map<String, Any?>>()
        if (!hasCalendarPermission()) return out
        val proj = arrayOf(
            CalendarContract.Calendars._ID,
            CalendarContract.Calendars.CALENDAR_DISPLAY_NAME,
            CalendarContract.Calendars.ACCOUNT_NAME,
            CalendarContract.Calendars.CALENDAR_ACCESS_LEVEL,
            CalendarContract.Calendars.VISIBLE,
        )
        contentResolver.query(CalendarContract.Calendars.CONTENT_URI, proj, null, null, null)?.use { c ->
            while (c.moveToNext()) {
                val access = c.getInt(3)
                out.add(mapOf(
                    "id" to c.getLong(0).toString(),
                    "name" to (c.getString(1) ?: ""),
                    "account" to (c.getString(2) ?: ""),
                    "writable" to (access >= CalendarContract.Calendars.CAL_ACCESS_CONTRIBUTOR),
                ))
            }
        }
        return out
    }

    private fun listEvents(start: Long, end: Long, ids: List<String>): List<Map<String, Any?>> {
        val out = mutableListOf<Map<String, Any?>>()
        if (!hasCalendarPermission() || ids.isEmpty()) return out
        val builder = CalendarContract.Instances.CONTENT_URI.buildUpon()
        ContentUris.appendId(builder, start)
        ContentUris.appendId(builder, end)
        val proj = arrayOf(
            CalendarContract.Instances.EVENT_ID,
            CalendarContract.Instances.TITLE,
            CalendarContract.Instances.BEGIN,
            CalendarContract.Instances.END,
            CalendarContract.Instances.EVENT_LOCATION,
            CalendarContract.Instances.ALL_DAY,
            CalendarContract.Instances.CALENDAR_ID,
            CalendarContract.Instances.DESCRIPTION,
            CalendarContract.Instances.CALENDAR_DISPLAY_NAME,
        )
        val sel = CalendarContract.Instances.CALENDAR_ID + " IN (" + ids.joinToString(",") { "?" } + ")"
        contentResolver.query(builder.build(), proj, sel, ids.toTypedArray(), CalendarContract.Instances.BEGIN + " ASC")?.use { c ->
            while (c.moveToNext()) {
                out.add(mapOf(
                    "id" to c.getLong(0).toString(),
                    "title" to (c.getString(1) ?: ""),
                    "start" to c.getLong(2),
                    "end" to c.getLong(3),
                    "location" to (c.getString(4) ?: ""),
                    "allDay" to (c.getInt(5) == 1),
                    "calendar" to c.getLong(6).toString(),
                    "description" to (c.getString(7) ?: ""),
                    "calendarName" to (c.getString(8) ?: ""),
                ))
            }
        }
        return out
    }

    /** Șterge evenimentele scrise de MySchedule (marcate în descriere), începând cu [from]. */
    private fun clearExported(calId: Long, from: Long): Int {
        if (!hasCalendarPermission()) return 0
        val sel = CalendarContract.Events.CALENDAR_ID + " = ? AND " +
            CalendarContract.Events.DESCRIPTION + " LIKE ? AND " +
            CalendarContract.Events.DTSTART + " >= ?"
        return contentResolver.delete(
            CalendarContract.Events.CONTENT_URI,
            sel,
            arrayOf(calId.toString(), "%[MySchedule]%", from.toString()),
        )
    }

    private fun exportEvents(calId: Long, events: List<Map<String, Any?>>): Int {
        if (!hasCalendarPermission()) return 0
        val from = System.currentTimeMillis() - 24L * 3600 * 1000
        clearExported(calId, from)
        var n = 0
        val tz = TimeZone.getDefault().id
        for (e in events) {
            val start = (e["start"] as Number).toLong()
            if (start < from) continue
            val values = ContentValues().apply {
                put(CalendarContract.Events.CALENDAR_ID, calId)
                put(CalendarContract.Events.TITLE, e["title"] as String? ?: "")
                put(CalendarContract.Events.DTSTART, start)
                put(CalendarContract.Events.DTEND, (e["end"] as Number).toLong())
                put(CalendarContract.Events.EVENT_LOCATION, e["location"] as String? ?: "")
                put(CalendarContract.Events.DESCRIPTION, e["description"] as String? ?: "[MySchedule]")
                put(CalendarContract.Events.EVENT_TIMEZONE, tz)
            }
            contentResolver.insert(CalendarContract.Events.CONTENT_URI, values)
            n++
        }
        return n
    }
}
