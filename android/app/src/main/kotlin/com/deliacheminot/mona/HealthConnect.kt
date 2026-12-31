package com.deliacheminot.mona

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.os.Build
import androidx.activity.ComponentActivity
import androidx.activity.result.ActivityResultLauncher
import androidx.health.connect.client.HealthConnectClient
import androidx.health.connect.client.HealthConnectFeatures
import androidx.health.connect.client.PermissionController
import androidx.health.connect.client.aggregate.AggregateMetric
import androidx.health.connect.client.permission.HealthPermission
import androidx.health.connect.client.records.ActiveCaloriesBurnedRecord
import androidx.health.connect.client.records.BloodPressureRecord
import androidx.health.connect.client.records.HeartRateRecord
import androidx.health.connect.client.records.HeartRateVariabilityRmssdRecord
import androidx.health.connect.client.records.HydrationRecord
import androidx.health.connect.client.records.NutritionRecord
import androidx.health.connect.client.records.Record
import androidx.health.connect.client.records.RestingHeartRateRecord
import androidx.health.connect.client.records.SleepSessionRecord
import androidx.health.connect.client.records.StepsRecord
import androidx.health.connect.client.records.WeightRecord
import androidx.health.connect.client.request.AggregateGroupByPeriodRequest
import androidx.health.connect.client.request.AggregateRequest
import androidx.health.connect.client.request.ReadRecordsRequest
import androidx.health.connect.client.time.TimeRangeFilter
import androidx.health.connect.client.units.Energy
import androidx.health.connect.client.units.Mass
import androidx.health.connect.client.units.Pressure
import androidx.health.connect.client.units.Volume
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.MethodChannel.MethodCallHandler
import java.time.Instant
import java.time.LocalDate
import java.time.Period
import java.time.ZoneId
import java.time.ZoneOffset
import kotlin.reflect.KClass
import kotlinx.coroutines.CancellationException
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch

/** @agent claude-opus-5-6 */
class HealthConnect : FlutterPlugin, ActivityAware, MethodCallHandler {
    private lateinit var context: Context
    private var channel: MethodChannel? = null
    private var activity: Activity? = null
    private var question: ActivityResultLauncher<Set<String>>? = null
    private var asked: MethodChannel.Result? = null
    private val scope = CoroutineScope(SupervisorJob() + Dispatchers.Main)
    private val client by lazy { HealthConnectClient.getOrCreate(context) }

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        channel = MethodChannel(binding.binaryMessenger, "net.ccbluex.nikki/health_connect")
            .also { it.setMethodCallHandler(this) }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        scope.cancel()
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
        if (status() == null) return
        question = (binding.activity as? ComponentActivity)?.activityResultRegistry?.register(
            "health_connect",
            PermissionController.createRequestPermissionResultContract(),
        ) { answerQuestion() }
    }

    override fun onDetachedFromActivity() {
        question?.unregister()
        question = null
        activity = null
        answerQuestion()
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        if (call.method == "ask") {
            ask(call, result)
            return
        }
        scope.launch {
            try {
                when (call.method) {
                    "access" -> result.success(access())
                    "firstDay" -> result.success(firstDay(call.values()))
                    "days" -> result.success(days(call.day("from"), call.day("until"), call.values()))
                    "nights" -> result.success(nights(call.day("from"), call.day("until")))
                    "minutesAsleep" -> result.success(minutesAsleep(call.time("start"), call.time("end")))
                    "openSettings" -> result.success(openSettings())
                    "giveBack" -> result.success(giveBack())
                    else -> result.notImplemented()
                }
            } catch (e: CancellationException) {
                throw e
            } catch (e: SecurityException) {
                result.error("denied", e.message, null)
            } catch (e: IllegalStateException) {
                result.error("busy", e.message, null)
            } catch (e: Exception) {
                result.error("failed", e.message, null)
            }
        }
    }

    private fun status(): Int? =
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) null
        else HealthConnectClient.getSdkStatus(context)

    private suspend fun access(): Map<String, Any> {
        val status = status()
        if (status != HealthConnectClient.SDK_AVAILABLE) {
            val isOutdated = status == HealthConnectClient.SDK_UNAVAILABLE_PROVIDER_UPDATE_REQUIRED
            return mapOf("store" to if (isOutdated) "outdated" else "missing")
        }
        val granted = if (isGivenBack) emptySet() else client.permissionController.getGrantedPermissions()
        return mapOf(
            "store" to "ready",
            "allowed" to RECORDS.filterValues { HealthPermission.getReadPermission(it) in granted }.keys.toList(),
            "offersHistory" to offersHistory(),
            "hasHistory" to (HealthPermission.PERMISSION_READ_HEALTH_DATA_HISTORY in granted),
        )
    }

    private fun offersHistory(): Boolean =
        client.features.getFeatureStatus(HealthConnectFeatures.FEATURE_READ_HEALTH_DATA_HISTORY) ==
            HealthConnectFeatures.FEATURE_STATUS_AVAILABLE

    private fun ask(call: MethodCall, result: MethodChannel.Result) {
        val launcher = question
        if (launcher == null || asked != null) {
            result.error("failed", "no question possible", null)
            return
        }
        if (isGivenBack) {
            result.error("restart", "the permissions end with this process", null)
            return
        }
        asked = result
        try {
            val permissions = call.values().map { HealthPermission.getReadPermission(RECORDS.getValue(it)) }.toSet()
            val history = setOf(HealthPermission.PERMISSION_READ_HEALTH_DATA_HISTORY)
                .filter { call.argument<Boolean>("history") == true && offersHistory() }
            launcher.launch(permissions + history)
        } catch (e: Exception) {
            asked = null
            result.error("failed", e.message, null)
        }
    }

    private fun answerQuestion() {
        asked?.success(null)
        asked = null
    }

    private suspend fun firstDay(values: List<String>): String? =
        values.mapNotNull { first(RECORDS.getValue(it)) }.minOrNull()?.toString()

    private suspend fun <T : Record> first(type: KClass<T>): LocalDate? =
        client.readRecords(
            ReadRecordsRequest(type, TimeRangeFilter.before(Instant.now()), ascendingOrder = true, pageSize = 1)
        ).records.firstOrNull()?.let { begin(it) }

    private fun begin(record: Record): LocalDate? = when (record) {
        is SleepSessionRecord -> date(record.startTime, record.startZoneOffset)
        is HeartRateRecord -> date(record.startTime, record.startZoneOffset)
        is RestingHeartRateRecord -> date(record.time, record.zoneOffset)
        is HeartRateVariabilityRmssdRecord -> date(record.time, record.zoneOffset)
        is BloodPressureRecord -> date(record.time, record.zoneOffset)
        is StepsRecord -> date(record.startTime, record.startZoneOffset)
        is ActiveCaloriesBurnedRecord -> date(record.startTime, record.startZoneOffset)
        is WeightRecord -> date(record.time, record.zoneOffset)
        is NutritionRecord -> date(record.startTime, record.startZoneOffset)
        is HydrationRecord -> date(record.startTime, record.startZoneOffset)
        else -> null
    }

    private fun date(time: Instant, offset: ZoneOffset?): LocalDate =
        time.atZone(offset ?: ZoneId.systemDefault()).toLocalDate()

    private suspend fun days(from: LocalDate, until: LocalDate, values: List<String>): Map<String, Map<String, Double>> {
        val days = mutableMapOf<String, MutableMap<String, Double>>()
        val totals = values.flatMap { TOTALS[it].orEmpty().entries }.associate { it.toPair() }
        if (totals.isNotEmpty()) {
            val groups = client.aggregateGroupByPeriod(
                AggregateGroupByPeriodRequest(totals.values.toSet(), between(from, until), Period.ofDays(1))
            )
            for (group in groups) {
                val day = days.getOrPut(group.startTime.toLocalDate().toString()) { mutableMapOf() }
                for ((kind, metric) in totals) number(kind, group.result[metric])?.let { day[kind] = it }
            }
        }
        if ("hrv" in values) {
            val sums = mutableMapOf<String, Pair<Double, Int>>()
            forEach(HeartRateVariabilityRmssdRecord::class, from, until) {
                val day = date(it.time, it.zoneOffset).toString()
                val (sum, count) = sums[day] ?: (0.0 to 0)
                sums[day] = sum + it.heartRateVariabilityMillis to count + 1
            }
            for ((day, total) in sums) {
                days.getOrPut(day) { mutableMapOf() }["hrv"] = total.first / total.second
            }
        }
        return days
    }

    private fun number(kind: String, value: Any?): Double? = when (value) {
        is Long -> value.toDouble()
        is Double -> value
        is Energy -> value.inKilocalories
        is Mass -> if (kind == "weight") value.inKilograms else value.inGrams
        is Pressure -> value.inMillimetersOfMercury
        is Volume -> value.inMilliliters
        else -> null
    }

    private suspend fun nights(from: LocalDate, until: LocalDate): List<Map<String, Any?>> = buildList {
        forEach(SleepSessionRecord::class, from, until) {
            add(
                mapOf(
                    "start" to it.startTime.toEpochMilli(),
                    "end" to it.endTime.toEpochMilli(),
                    "offset" to it.endZoneOffset?.totalSeconds,
                )
            )
        }
    }

    private suspend fun minutesAsleep(start: Instant, end: Instant): Double? =
        client.aggregate(
            AggregateRequest(setOf(SleepSessionRecord.SLEEP_DURATION_TOTAL), TimeRangeFilter.between(start, end))
        )[SleepSessionRecord.SLEEP_DURATION_TOTAL]?.let { it.seconds / 60.0 }

    private suspend fun <T : Record> forEach(
        type: KClass<T>, from: LocalDate, until: LocalDate, take: (T) -> Unit,
    ) {
        var token: String? = null
        do {
            val page = client.readRecords(ReadRecordsRequest(type, between(from, until), pageToken = token))
            page.records.forEach(take)
            val next = page.pageToken?.takeIf { it.isNotEmpty() && it != token }
            token = next
        } while (next != null)
    }

    private fun between(from: LocalDate, until: LocalDate): TimeRangeFilter =
        TimeRangeFilter.between(from.atStartOfDay(), until.atStartOfDay())

    private fun openSettings() {
        requireNotNull(activity).startActivity(Intent(HealthConnectClient.ACTION_HEALTH_CONNECT_SETTINGS))
    }

    private suspend fun giveBack() {
        if (status() != HealthConnectClient.SDK_AVAILABLE) return
        client.permissionController.revokeAllPermissions()
        isGivenBack = client.permissionController.getGrantedPermissions().isNotEmpty()
    }

    private fun MethodCall.values(): List<String> = argument<List<String>>("values").orEmpty()

    private fun MethodCall.day(name: String): LocalDate = LocalDate.parse(requireNotNull(argument<String>(name)))

    private fun MethodCall.time(name: String): Instant =
        Instant.ofEpochMilli(requireNotNull(argument<Number>(name)).toLong())

    private companion object {
        var isGivenBack = false
        val RECORDS: Map<String, KClass<out Record>> = mapOf(
            "sleep" to SleepSessionRecord::class,
            "heartRate" to HeartRateRecord::class,
            "restingHeartRate" to RestingHeartRateRecord::class,
            "hrv" to HeartRateVariabilityRmssdRecord::class,
            "bloodPressure" to BloodPressureRecord::class,
            "steps" to StepsRecord::class,
            "activeEnergy" to ActiveCaloriesBurnedRecord::class,
            "weight" to WeightRecord::class,
            "food" to NutritionRecord::class,
            "water" to HydrationRecord::class,
        )
        val TOTALS: Map<String, Map<String, AggregateMetric<*>>> = mapOf(
            "heartRate" to mapOf("heart_rate" to HeartRateRecord.BPM_AVG),
            "restingHeartRate" to mapOf("resting_heart_rate" to RestingHeartRateRecord.BPM_AVG),
            "bloodPressure" to mapOf(
                "systolic" to BloodPressureRecord.SYSTOLIC_AVG,
                "diastolic" to BloodPressureRecord.DIASTOLIC_AVG,
            ),
            "steps" to mapOf("steps" to StepsRecord.COUNT_TOTAL),
            "activeEnergy" to mapOf("active_energy" to ActiveCaloriesBurnedRecord.ACTIVE_CALORIES_TOTAL),
            "weight" to mapOf("weight" to WeightRecord.WEIGHT_AVG),
            "food" to mapOf(
                "energy" to NutritionRecord.ENERGY_TOTAL,
                "carbs" to NutritionRecord.TOTAL_CARBOHYDRATE_TOTAL,
                "protein" to NutritionRecord.PROTEIN_TOTAL,
                "fat" to NutritionRecord.TOTAL_FAT_TOTAL,
            ),
            "water" to mapOf("water" to HydrationRecord.VOLUME_TOTAL),
        )
    }
}
