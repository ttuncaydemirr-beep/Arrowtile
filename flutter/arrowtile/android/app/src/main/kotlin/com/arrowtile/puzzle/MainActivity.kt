package com.arrowtile.puzzle

import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.os.SystemClock
import android.provider.Settings
import androidx.activity.ComponentActivity
import androidx.activity.enableEdgeToEdge
import androidx.core.view.WindowCompat
import com.google.android.gms.games.PlayGames
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    // 1.2.2 (docs/28): targetSdk 35+ için kenardan kenara geriye uyumluluk (Play: "Edge-to-edge may not display for all users").
    // enableEdgeToEdge, super.onCreate'ten ÖNCE çağrılır. FlutterActivity ComponentActivity ise androidx.activity yolu; değilse
    // (eski gömme) WindowCompat ile aynı sonuç. Çubuk renklerini Dart tarafı değil bu çağrı (saydam) belirler.
    override fun onCreate(savedInstanceState: Bundle?) {
        val self: Any = this
        if (self is ComponentActivity) {
            self.enableEdgeToEdge()
        } else {
            WindowCompat.setDecorFitsSystemWindows(window, false)
        }
        super.onCreate(savedInstanceState)
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // UMP (Google Kullanıcı Mesajlaşma Platformu), TCF tercihlerini varsayılan SharedPreferences'a yazar (IABTCF_*).
        // Flutter tarafı bunları yalnızca Firebase Analytics onay sinyallerini (Consent Mode) türetmek için okur (docs/19).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.arrowtile.puzzle/consent")
            .setMethodCallHandler { call, result ->
                if (call.method == "tcf") {
                    try {
                        val sp = applicationContext.getSharedPreferences(applicationContext.packageName + "_preferences", Context.MODE_PRIVATE) // varsayılan tercih dosyası
                        val applies = try { sp.getInt("IABTCF_gdprApplies", 0) } catch (e: Exception) { 0 }
                        val purposes = try { sp.getString("IABTCF_PurposeConsents", "") ?: "" } catch (e: Exception) { "" }
                        result.success(mapOf("gdprApplies" to applies, "purposeConsents" to purposes))
                    } catch (e: Exception) {
                        result.success(null)
                    }
                } else {
                    result.notImplemented()
                }
            }
        // 1.1.4 (docs/21): Tanılama ekranındaki "Paylaş" — düz metni Android paylaşım penceresiyle gönderir (WhatsApp, e-posta…).
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.arrowtile.puzzle/share")
            .setMethodCallHandler { call, result ->
                if (call.method == "text") {
                    try {
                        val text = call.argument<String>("text") ?: ""
                        val subject = call.argument<String>("subject") ?: ""
                        val send = Intent(Intent.ACTION_SEND).apply {
                            type = "text/plain"
                            putExtra(Intent.EXTRA_TEXT, text)
                            putExtra(Intent.EXTRA_SUBJECT, subject)
                        }
                        startActivity(Intent.createChooser(send, null))
                        result.success(true)
                    } catch (e: Exception) {
                        result.success(false)
                    }
                } else if (call.method == "whatsapp") {
                    // 1.4.0 Faz B (docs/31 karar 4): davet yalnızca WhatsApp'a; WhatsApp yoksa genel paylaşım penceresi.
                    // Kurulu mu diye önceden SORULMAZ (paket görünürlüğü / <queries> gerekmez): doğrudan denenir, bulunamazsa seçici açılır.
                    // Dönüş: "whatsapp" | "chooser" | "fail". Kişi listesine erişilmez, izin gerekmez.
                    val text = call.argument<String>("text") ?: ""
                    val send = Intent(Intent.ACTION_SEND).apply {
                        type = "text/plain"
                        putExtra(Intent.EXTRA_TEXT, text)
                    }
                    try {
                        startActivity(Intent(send).setPackage("com.whatsapp"))
                        result.success("whatsapp")
                    } catch (e: ActivityNotFoundException) {
                        try {
                            startActivity(Intent.createChooser(send, null))
                            result.success("chooser")
                        } catch (e2: Exception) {
                            result.success("fail")
                        }
                    } catch (e: Exception) {
                        result.success("fail")
                    }
                } else {
                    result.notImplemented()
                }
            }
        // 1.4.0 Faz B (docs/31 karar 10): Play Games açılışta sessizce giriş yapmış mı? Yalnızca evet/hayır döner; oyuncu adı ve
        // kimliği OKUNMAZ (games_services eklentisinin oyuncu akışı dinlendiği anda kimliği okur; o akış yalnızca "Sıralamaya katıl"dan
        // sonra kullanılır). Hata / Google Play hizmetleri yok → false.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.arrowtile.puzzle/pg")
            .setMethodCallHandler { call, result ->
                if (call.method == "isAuthenticated") {
                    try {
                        PlayGames.getGamesSignInClient(this).isAuthenticated
                            .addOnCompleteListener { task ->
                                result.success(task.isSuccessful && task.result?.isAuthenticated == true)
                            }
                    } catch (e: Exception) {
                        result.success(false)
                    }
                } else if (call.method == "boot") {
                    // 1.5.2: telefonun saati elle değiştirildi mi? [açılış sayısı, duvar saati − açılıştan beri geçen süre]. İzin yok,
                    // kimlik değil; yalnız haftalık puanı korumak için cihazda tutulur, hiçbir yere gönderilmez.
                    try {
                        val boot = Settings.Global.getInt(contentResolver, Settings.Global.BOOT_COUNT)
                        result.success(listOf(boot.toLong(), System.currentTimeMillis() - SystemClock.elapsedRealtime()))
                    } catch (e: Exception) {
                        result.success(null)
                    }
                } else {
                    result.notImplemented()
                }
            }
    }
}
