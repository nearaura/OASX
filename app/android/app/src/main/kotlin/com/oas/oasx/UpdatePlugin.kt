package com.oas.oasx

import android.app.Activity
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageInfo
import android.content.pm.PackageInstaller
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest
import java.util.concurrent.Executors
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Self-update through the system PackageInstaller. The APK is streamed into a
 * session, the system owns the confirmation dialog, and the session broadcast
 * reports the result. The process may be replaced before that broadcast arrives;
 * Dart confirms the installed version from PackageInfo on the next launch.
 */
class UpdatePlugin(
    private val context: Context,
    private val activity: Activity?,
    messenger: BinaryMessenger,
) : MethodChannel.MethodCallHandler {
    private val channel = MethodChannel(messenger, "oasx/update")
    private val executor = Executors.newSingleThreadExecutor()

    fun register() {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "inspect" -> result.success(inspect())
            "openInstallPermission" -> result.success(openInstallPermission())
            "install" -> {
                val path = call.argument<String>("path")
                if (path == null) {
                    result.success(mapOf("status" to "failed", "message" to "Missing APK path."))
                    return
                }
                val expectedVersionName = call.argument<String>("expectedVersionName")
                val expectedVersionCode = call.argument<Number>("expectedVersionCode")?.toLong()
                executor.execute {
                    install(path, expectedVersionName, expectedVersionCode, result)
                }
            }
            else -> result.notImplemented()
        }
    }

    private fun inspect(): Map<String, Any?> {
        val pkg = context.packageManager.getPackageInfo(context.packageName, 0)
        return mapOf(
            "architecture" to Build.SUPPORTED_ABIS.firstOrNull(),
            "versionName" to pkg.versionName,
            "versionCode" to versionCodeOf(pkg),
            "canRequestInstalls" to canRequestInstalls(),
            "freeBytes" to context.filesDir.usableSpace,
        )
    }

    private fun canRequestInstalls(): Boolean =
        Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
            context.packageManager.canRequestPackageInstalls()

    private fun openInstallPermission(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return true
        val intents = listOf(
            Intent(
                Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                Uri.parse("package:${context.packageName}"),
            ),
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:${context.packageName}"),
            ),
        )
        for (intent in intents) {
            val started = runCatching {
                if (activity != null) {
                    activity.startActivity(intent)
                } else {
                    context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
                }
            }.isSuccess
            if (started) return true
        }
        return false
    }

    private fun install(
        path: String,
        expectedVersionName: String?,
        expectedVersionCode: Long?,
        result: MethodChannel.Result,
    ) {
        val completed = AtomicBoolean(false)
        fun finish(value: Map<String, Any?>) {
            if (!completed.compareAndSet(false, true)) return
            Handler(Looper.getMainLooper()).post { result.success(value) }
        }
        val apk = File(path)
        if (!apk.exists()) {
            finish(mapOf("status" to "failed", "message" to "The downloaded APK is missing."))
            return
        }
        if (!canRequestInstalls()) {
            finish(mapOf("status" to "permissionRequired"))
            return
        }
        val validation = validate(apk, expectedVersionName, expectedVersionCode)
        if (validation != null) {
            finish(validation)
            return
        }

        val installer = context.packageManager.packageInstaller
        val params = PackageInstaller.SessionParams(
            PackageInstaller.SessionParams.MODE_FULL_INSTALL,
        ).apply {
            setAppPackageName(context.packageName)
            setSize(apk.length())
            setInstallReason(PackageManager.INSTALL_REASON_USER)
        }
        val sessionId = try {
            installer.createSession(params)
        } catch (error: Exception) {
            finish(failure(error))
            return
        }
        try {
            installer.openSession(sessionId).use { session ->
                apk.inputStream().use { input ->
                    session.openWrite("base.apk", 0, apk.length()).use { output ->
                        input.copyTo(output, 1 shl 16)
                        session.fsync(output)
                    }
                }
                val action = "${context.packageName}.OASX_UPDATE_STATUS.$sessionId.${System.nanoTime()}"
                registerReceiver(sessionId, action, ::finish)
                val flags = PendingIntent.FLAG_UPDATE_CURRENT or
                    (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                        PendingIntent.FLAG_MUTABLE
                    } else {
                        0
                    })
                val pending = PendingIntent.getBroadcast(
                    context,
                    sessionId,
                    Intent(action).setPackage(context.packageName),
                    flags,
                )
                session.commit(pending.intentSender)
            }
        } catch (error: Exception) {
            runCatching { installer.abandonSession(sessionId) }
            finish(failure(error))
        }
    }

    private fun validate(
        apk: File,
        expectedVersionName: String?,
        expectedVersionCode: Long?,
    ): Map<String, Any?>? {
        val archive = archiveInfo(apk)
            ?: return mapOf("status" to "invalid", "message" to "The APK could not be read.")
        val installed = installedInfo()
        val archiveVersionCode = versionCodeOf(archive)
        val installedVersionCode = versionCodeOf(installed)
        if (archive.packageName != context.packageName) {
            return mapOf("status" to "invalid", "message" to "The APK package name does not match OASX.")
        }
        val matches = signersMatch(archive, installed)
        if (matches != true) {
            return mapOf(
                "status" to "signature",
                "message" to if (matches == null) {
                    "The APK signatures could not be verified."
                } else {
                    "The APK is signed by a different key than the installed OASX."
                },
            )
        }
        if (archiveVersionCode < installedVersionCode) {
            return mapOf("status" to "downgrade", "message" to "The APK is older than the installed version.")
        }
        if (expectedVersionCode != null && archiveVersionCode != expectedVersionCode) {
            return mapOf("status" to "invalid", "message" to "The APK version code does not match the update manifest.")
        }
        if (expectedVersionName != null && archive.versionName != expectedVersionName) {
            return mapOf("status" to "invalid", "message" to "The APK version name does not match the update manifest.")
        }
        return null
    }

    private fun registerReceiver(
        sessionId: Int,
        action: String,
        finish: (Map<String, Any?>) -> Unit,
    ) {
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(ctx: Context, intent: Intent) {
                val status = intent.getIntExtra(
                    PackageInstaller.EXTRA_STATUS,
                    PackageInstaller.STATUS_FAILURE,
                )
                val message = intent.getStringExtra(PackageInstaller.EXTRA_STATUS_MESSAGE)
                if (status == PackageInstaller.STATUS_PENDING_USER_ACTION) {
                    val dialog = confirmIntent(intent)
                    if (dialog != null && startConfirm(dialog)) return
                    runCatching { context.packageManager.packageInstaller.abandonSession(sessionId) }
                }
                runCatching { context.unregisterReceiver(this) }
                finish(mapOf("status" to statusName(status, message), "message" to message))
            }
        }
        val filter = IntentFilter(action)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            context.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            context.registerReceiver(receiver, filter)
        }
    }

    private fun startConfirm(dialog: Intent): Boolean = runCatching {
        if (activity != null) {
            activity.startActivity(dialog)
        } else {
            context.startActivity(dialog.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        }
    }.isSuccess

    private fun confirmIntent(intent: Intent): Intent? =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            intent.getParcelableExtra(Intent.EXTRA_INTENT, Intent::class.java)
        } else {
            @Suppress("DEPRECATION")
            intent.getParcelableExtra(Intent.EXTRA_INTENT)
        }

    private fun archiveInfo(apk: File): PackageInfo? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val info = context.packageManager.getPackageArchiveInfo(
                apk.path,
                PackageManager.GET_SIGNING_CERTIFICATES,
            )
            if (info?.signingInfo != null) return info
        }
        @Suppress("DEPRECATION")
        return context.packageManager.getPackageArchiveInfo(
            apk.path,
            PackageManager.GET_SIGNATURES,
        )
    }

    private fun installedInfo(): PackageInfo =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            context.packageManager.getPackageInfo(
                context.packageName,
                PackageManager.GET_SIGNING_CERTIFICATES,
            )
        } else {
            @Suppress("DEPRECATION")
            context.packageManager.getPackageInfo(
                context.packageName,
                PackageManager.GET_SIGNATURES,
            )
        }

    private fun signers(info: PackageInfo): Pair<Set<String>, Set<String>>? {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            info.signingInfo?.let { signing ->
                val current = signing.apkContentsSigners.map(::fingerprint).toSet()
                val history = if (signing.hasMultipleSigners()) {
                    current
                } else {
                    signing.signingCertificateHistory.map(::fingerprint).toSet() + current
                }
                return current to history
            }
        }
        @Suppress("DEPRECATION")
        val legacy = info.signatures?.map(::fingerprint)?.toSet() ?: return null
        return legacy to legacy
    }

    private fun signersMatch(archive: PackageInfo, installed: PackageInfo): Boolean? {
        val (newCurrent, newHistory) = signers(archive) ?: return null
        val (oldCurrent, _) = signers(installed) ?: return null
        if (newCurrent.isEmpty() || oldCurrent.isEmpty()) return null
        return newCurrent == oldCurrent ||
            (
                newCurrent.size == 1 &&
                    oldCurrent.size == 1 &&
                    newHistory.containsAll(oldCurrent)
                )
    }

    private fun fingerprint(signature: android.content.pm.Signature): String =
        MessageDigest.getInstance("SHA-256")
            .digest(signature.toByteArray())
            .joinToString("") { "%02x".format(it) }

    private fun failure(error: Exception): Map<String, Any?> {
        val message = error.message.orEmpty()
        val status = if (
            error is java.io.IOException &&
            (message.contains("ENOSPC") ||
                message == "Requested internal only, but not enough space")
        ) {
            "storage"
        } else {
            "failed"
        }
        return mapOf("status" to status, "message" to error.message)
    }

    private fun statusName(status: Int, message: String?): String {
        val text = message.orEmpty()
        return when {
            status == PackageInstaller.STATUS_SUCCESS -> "installed"
            text.contains("UPDATE_INCOMPATIBLE") ||
                text.contains("signatures do not match", ignoreCase = true) -> "signature"
            text.contains("VERSION_DOWNGRADE") -> "downgrade"
            status == PackageInstaller.STATUS_FAILURE_ABORTED -> "cancelled"
            status == PackageInstaller.STATUS_FAILURE_BLOCKED -> "blocked"
            status == PackageInstaller.STATUS_FAILURE_CONFLICT -> "conflict"
            status == PackageInstaller.STATUS_FAILURE_INCOMPATIBLE -> "incompatible"
            status == PackageInstaller.STATUS_FAILURE_INVALID -> "invalid"
            status == PackageInstaller.STATUS_FAILURE_STORAGE -> "storage"
            else -> "failed"
        }
    }

    private companion object {
        fun versionCodeOf(info: PackageInfo): Long =
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                info.longVersionCode
            } else {
                @Suppress("DEPRECATION")
                info.versionCode.toLong()
            }
    }
}
