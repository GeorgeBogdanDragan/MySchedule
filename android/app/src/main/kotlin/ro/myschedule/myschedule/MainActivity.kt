package ro.myschedule.myschedule

import android.content.Intent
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
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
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
}
