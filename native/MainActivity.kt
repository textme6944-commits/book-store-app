package com.example.book_store

import android.app.Activity
import android.app.PendingIntent
import android.content.ComponentName
import android.content.ContentValues
import android.content.Context
import android.content.Intent
import android.content.ServiceConnection
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Environment
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.provider.MediaStore
import com.android.vending.billing.IInAppBillingService
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONObject
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {
    private val CHANNEL = "book_store/iap"
    private val REQ_PURCHASE = 1001

    private var pendingResult: MethodChannel.Result? = null
    private var pendingPurchasesResult: MethodChannel.Result? = null
    private var billingService: IInAppBillingService? = null
    private var serviceConnection: ServiceConnection? = null
    private var boundPackage: String? = null
    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "detectStore" -> result.success(detectStore())
                    "purchase" -> {
                        val store = call.argument<String>("store") ?: ""
                        val productId = call.argument<String>("productId") ?: ""
                        val payload = call.argument<String>("payload") ?: ""
                        startPurchase(store, productId, payload, result)
                    }
                    "getPurchases" -> {
                        val store = call.argument<String>("store") ?: ""
                        fetchPurchases(store, result)
                    }
                    "savePdfToDownloads" -> {
                        val filePath = call.argument<String>("filePath") ?: ""
                        val fileName = call.argument<String>("fileName") ?: "book.pdf"
                        savePdfToDownloads(filePath, fileName, result)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun isPackageInstalled(pkg: String): Boolean {
        return try {
            packageManager.getPackageInfo(pkg, 0)
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun detectStore(): String {
        if (isPackageInstalled("com.farsitel.bazaar")) return "bazaar"
        if (isPackageInstalled("ir.mservices.market")) return "myket"
        return "none"
    }

    private fun getStoreConfig(store: String): Pair<String, String>? {
        return when (store) {
            "bazaar" -> Pair("com.farsitel.bazaar", "ir.cafebazaar.pardakht.InAppBillingService.BIND")
            "myket" -> Pair("ir.mservices.market", "ir.mservices.market.InAppBillingService.BIND")
            else -> null
        }
    }

    private fun bindBilling(store: String, onConnected: () -> Unit, onError: (String) -> Unit) {
        val config = getStoreConfig(store)
        if (config == null) {
            onError("فروشگاه پشتیبانی نمی‌شود")
            return
        }
        val (pkg, action) = config
        boundPackage = pkg

        serviceConnection = object : ServiceConnection {
            override fun onServiceConnected(name: ComponentName?, service: IBinder?) {
                billingService = IInAppBillingService.Stub.asInterface(service)
                onConnected()
            }

            override fun onServiceDisconnected(name: ComponentName?) {
                billingService = null
            }
        }

        try {
            val intent = Intent(action).apply { setPackage(pkg) }
            val bound = bindService(intent, serviceConnection, Context.BIND_AUTO_CREATE)
            if (!bound) {
                onError("اتصال به سرویس پرداخت فروشگاه ممکن نشد")
                unbindBilling()
            }
        } catch (e: Exception) {
            onError("خطا در اتصال به فروشگاه: ${e.message}")
        }
    }

    private fun unbindBilling() {
        try {
            val conn = serviceConnection
            if (conn != null) {
                unbindService(conn)
            }
        } catch (_: Exception) {
        }
        serviceConnection = null
        billingService = null
    }

    private fun startPurchase(store: String, productId: String, payload: String, result: MethodChannel.Result) {
        if (pendingResult != null) {
            result.success(mapOf("status" to "failed", "message" to "یک پرداخت دیگر در حال انجام است"))
            return
        }
        pendingResult = result

        bindBilling(
            store = store,
            onConnected = {
                executor.execute {
                    try {
                        val service = billingService
                        if (service == null) {
                            mainHandler.post {
                                pendingResult?.success(mapOf("status" to "failed", "message" to "سرویس پرداخت آماده نیست"))
                                pendingResult = null
                                unbindBilling()
                            }
                            return@execute
                        }
                        val response = service.getBuyIntent(3, packageName, productId, "inapp", payload)
                        val responseCode = response.getInt("RESPONSE_CODE", 1)
                        if (responseCode == 0) {
                            val pendingIntent: PendingIntent? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                                response.getParcelable("BUY_INTENT", PendingIntent::class.java)
                            } else {
                                @Suppress("DEPRECATION")
                                response.getParcelable("BUY_INTENT")
                            }
                            mainHandler.post {
                                if (pendingIntent == null) {
                                    pendingResult?.success(mapOf("status" to "failed", "message" to "پنجره پرداخت دریافت نشد"))
                                    pendingResult = null
                                    unbindBilling()
                                } else {
                                    try {
                                        startIntentSenderForResult(pendingIntent.intentSender, REQ_PURCHASE, null, 0, 0, 0)
                                    } catch (e: Exception) {
                                        pendingResult?.success(mapOf("status" to "failed", "message" to "خطا در باز کردن درگاه: ${e.message}"))
                                        pendingResult = null
                                        unbindBilling()
                                    }
                                }
                            }
                        } else {
                            mainHandler.post {
                                pendingResult?.success(mapOf("status" to "failed", "message" to "این محصول در پنل فروشگاه تعریف نشده یا خطای کد $responseCode"))
                                pendingResult = null
                                unbindBilling()
                            }
                        }
                    } catch (e: Exception) {
                        mainHandler.post {
                            pendingResult?.success(mapOf("status" to "failed", "message" to "خطا در پرداخت: ${e.message}"))
                            pendingResult = null
                            unbindBilling()
                        }
                    }
                }
            },
            onError = { msg ->
                pendingResult?.success(mapOf("status" to "failed", "message" to msg))
                pendingResult = null
                unbindBilling()
            }
        )
    }

    private fun fetchPurchases(store: String, result: MethodChannel.Result) {
        if (pendingPurchasesResult != null) {
            result.success(listOf<String>())
            return
        }
        pendingPurchasesResult = result

        bindBilling(
            store = store,
            onConnected = {
                executor.execute {
                    try {
                        val service = billingService
                        val response = service?.getPurchases(3, packageName, "inapp", null)
                        val items = response?.getStringArrayList("INAPP_PURCHASE_DATA_LIST") ?: arrayListOf()
                        val productIds = mutableListOf<String>()
                        for (item in items) {
                            try {
                                val json = JSONObject(item)
                                val pid = json.optString("productId")
                                if (pid.isNotEmpty()) productIds.add(pid)
                            } catch (_: Exception) {
                            }
                        }
                        mainHandler.post {
                            pendingPurchasesResult?.success(productIds)
                            pendingPurchasesResult = null
                            unbindBilling()
                        }
                    } catch (e: Exception) {
                        mainHandler.post {
                            pendingPurchasesResult?.success(listOf<String>())
                            pendingPurchasesResult = null
                            unbindBilling()
                        }
                    }
                }
            },
            onError = {
                pendingPurchasesResult?.success(listOf<String>())
                pendingPurchasesResult = null
                unbindBilling()
            }
        )
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_PURCHASE) {
            val res = pendingResult
            pendingResult = null
            val storePkg = boundPackage
            unbindBilling()

            if (res == null) return
            if (data == null) {
                res.success(mapOf("status" to "canceled", "message" to "پرداخت لغو شد"))
                return
            }

            val responseCode = data.getIntExtra("RESPONSE_CODE", 1)
            val purchaseData = data.getStringExtra("INAPP_PURCHASE_DATA")
            val signature = data.getStringExtra("INAPP_DATA_SIGNATURE")

            if (responseCode == 0 && purchaseData != null) {
                res.success(
                    mapOf(
                        "status" to "success",
                        "purchaseData" to purchaseData,
                        "signature" to (signature ?: ""),
                        "store" to (storePkg ?: "")
                    )
                )
            } else if (responseCode == 1) {
                res.success(mapOf("status" to "canceled", "message" to "پرداخت توسط کاربر لغو شد"))
            } else {
                res.success(mapOf("status" to "failed", "message" to "خطای پرداخت با کد $responseCode"))
            }
        }
    }

    private fun savePdfToDownloads(filePath: String, fileName: String, result: MethodChannel.Result) {
        executor.execute {
            try {
                val src = File(filePath)
                if (!src.exists()) {
                    mainHandler.post { result.error("NO_FILE", "فایل PDF پیدا نشد", null) }
                    return@execute
                }
                val safeName = if (fileName.endsWith(".pdf", ignoreCase = true)) fileName else "$fileName.pdf"

                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    val values = ContentValues().apply {
                        put(MediaStore.Downloads.DISPLAY_NAME, safeName)
                        put(MediaStore.Downloads.MIME_TYPE, "application/pdf")
                        put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                        put(MediaStore.Downloads.IS_PENDING, 1)
                    }
                    val resolver = contentResolver
                    val uri: Uri? = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                    if (uri == null) {
                        mainHandler.post { result.error("SAVE_ERROR", "ساخت فایل در Downloads ممکن نشد", null) }
                        return@execute
                    }
                    resolver.openOutputStream(uri)?.use { out ->
                        FileInputStream(src).use { input ->
                            input.copyTo(out)
                        }
                    }
                    values.clear()
                    values.put(MediaStore.Downloads.IS_PENDING, 0)
                    resolver.update(uri, values, null, null)
                    mainHandler.post { result.success("Downloads/$safeName") }
                } else {
                    @Suppress("DEPRECATION")
                    val downloads = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
                    if (!downloads.exists()) downloads.mkdirs()
                    val dest = File(downloads, safeName)
                    FileInputStream(src).use { input ->
                        FileOutputStream(dest).use { out ->
                            input.copyTo(out)
                        }
                    }
                    mainHandler.post { result.success(dest.absolutePath) }
                }
            } catch (e: Exception) {
                mainHandler.post { result.error("SAVE_ERROR", "خطا در ذخیره فایل: ${e.message}", null) }
            }
        }
    }

    override fun onDestroy() {
        unbindBilling()
        executor.shutdown()
        super.onDestroy()
    }
}
