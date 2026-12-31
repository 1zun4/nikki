package com.deliacheminot.mona

import android.app.Instrumentation
import androidx.health.connect.client.HealthConnectClient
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
import androidx.health.connect.client.records.metadata.Metadata
import androidx.health.connect.client.units.Energy
import androidx.health.connect.client.units.Mass
import androidx.health.connect.client.units.Pressure
import androidx.health.connect.client.units.Volume
import java.time.Instant
import java.time.LocalDate
import java.time.ZoneId
import java.time.ZoneOffset
import kotlinx.coroutines.runBlocking

/** @agent claude-opus-5-6 */
object HealthSamples {
    private val zone = ZoneId.systemDefault()
    private val yesterday = LocalDate.now(zone).minusDays(1)

    fun write(instrumentation: Instrumentation) = runBlocking {
        val context = instrumentation.targetContext
        for (type in TYPES) {
            instrumentation.uiAutomation.grantRuntimePermission(
                context.packageName, HealthPermission.getWritePermission(type)
            )
        }
        val client = HealthConnectClient.getOrCreate(context)
        client.insertRecords(day())
        for (part in heartRates().chunked(10)) client.insertRecords(part)
    }

    private fun day(): List<Record> = listOf(
        StepsRecord(at(9), offset(9), at(10), offset(10), 3000, data("steps 1")),
        StepsRecord(at(17), offset(17), at(18), offset(18), 4200, data("steps 2")),
        SleepSessionRecord(
            at(-1), offset(-1), at(7), offset(7), data("sleep"),
            stages = listOf(
                SleepSessionRecord.Stage(at(-1), at(3), SleepSessionRecord.STAGE_TYPE_LIGHT),
                SleepSessionRecord.Stage(at(3), at(4), SleepSessionRecord.STAGE_TYPE_AWAKE),
                SleepSessionRecord.Stage(at(4), at(7), SleepSessionRecord.STAGE_TYPE_DEEP),
            ),
        ),
        RestingHeartRateRecord(at(8), offset(8), 58, data("resting")),
        HeartRateVariabilityRmssdRecord(at(2), offset(2), 40.0, data("hrv 1")),
        HeartRateVariabilityRmssdRecord(at(5), offset(5), 50.0, data("hrv 2")),
        BloodPressureRecord(
            time = at(8), zoneOffset = offset(8), metadata = data("pressure"),
            systolic = Pressure.millimetersOfMercury(118.0),
            diastolic = Pressure.millimetersOfMercury(76.0),
        ),
        ActiveCaloriesBurnedRecord(at(17), offset(17), at(18), offset(18), Energy.kilocalories(320.0), data("active")),
        WeightRecord(at(7), offset(7), Mass.kilograms(74.4), data("weight")),
        HydrationRecord(at(12), offset(12), at(13), offset(13), Volume.milliliters(1250.0), data("water")),
        NutritionRecord(
            startTime = at(12), startZoneOffset = offset(12), endTime = at(13), endZoneOffset = offset(13),
            metadata = data("food"),
            energy = Energy.kilocalories(1800.0), protein = Mass.grams(80.0),
            totalCarbohydrate = Mass.grams(210.0), totalFat = Mass.grams(60.0),
        ),
    )

    private fun heartRates(): List<Record> = List(100) { number ->
        val start = at(0).plusSeconds(number * 840L)
        HeartRateRecord(
            startTime = start, startZoneOffset = offset(0),
            endTime = start.plusSeconds(839), endZoneOffset = offset(0),
            samples = List(1000) {
                HeartRateRecord.Sample(start.plusMillis(it * 830L), if (it % 2 == 0) 60 else 80)
            },
            metadata = data("heart rate $number"),
        )
    }

    private fun at(hour: Int): Instant =
        yesterday.atStartOfDay().plusHours(hour.toLong()).atZone(zone).toInstant()

    private fun offset(hour: Int): ZoneOffset = zone.rules.getOffset(at(hour))

    private fun data(id: String): Metadata = Metadata.manualEntry(clientRecordId = "$yesterday $id")

    private val TYPES = setOf(
        SleepSessionRecord::class, HeartRateRecord::class, RestingHeartRateRecord::class,
        HeartRateVariabilityRmssdRecord::class, BloodPressureRecord::class, StepsRecord::class,
        ActiveCaloriesBurnedRecord::class, WeightRecord::class, NutritionRecord::class, HydrationRecord::class,
    )
}
