package com.amrabdelhameed.ella_lyaabdoon
import java.time.LocalDate
import android.content.Context
import android.content.Intent
import android.net.Uri
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.glance.*
import androidx.glance.action.ActionParameters
import androidx.glance.action.clickable
import androidx.glance.appwidget.GlanceAppWidget
import androidx.glance.appwidget.action.ActionCallback
import androidx.glance.appwidget.action.actionRunCallback
import androidx.glance.appwidget.provideContent
import androidx.glance.appwidget.cornerRadius
import androidx.glance.layout.*
import androidx.glance.text.*
import androidx.glance.unit.ColorProvider
import androidx.glance.state.GlanceStateDefinition
import es.antonborri.home_widget.HomeWidgetGlanceState
import es.antonborri.home_widget.HomeWidgetGlanceStateDefinition
import es.antonborri.home_widget.HomeWidgetBackgroundIntent
import es.antonborri.home_widget.HomeWidgetGlanceWidgetReceiver

class PrayerRewardGlanceWidget : GlanceAppWidget() {

    override val stateDefinition: GlanceStateDefinition<*>?
        get() = HomeWidgetGlanceStateDefinition()

    override suspend fun provideGlance(context: Context, id: GlanceId) {
        provideContent {
            val state = currentState<HomeWidgetGlanceState>()
            val prefs = state.preferences

            val period = prefs.getString("current_period", null) ?: "إلا ليعبدون"
            val title = prefs.getString("reward_title", null) ?: "افتح التطبيق"
            val desc = prefs.getString("reward_description", null) ?: "اضغط للتحديث"
            val time = prefs.getString("update_time", null) ?: "..."
            val rewardId = prefs.getString("reward_id", null) ?: ""
            val rewardLevel = prefs.getString("reward_level", null) ?: ""

            // Store current reward ID for zikr done action
            val appPrefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            appPrefs.edit().putString("flutter.current_reward_id", rewardId).apply()

            val counterValue = prefs.getString("counter_value", "0") ?: "0"
            val counterVisible = prefs.getString("counter_visible", "false")?.toBoolean() ?: false
            val allDone = prefs.getString("all_done", "false")?.toBoolean() ?: false

            CompactWidgetContent(period, title, desc, time, counterValue, counterVisible, allDone, rewardLevel)
        }
    }
}

private fun to12Hour(time: String): String {
    return try {
        val parts = time.split(":")
        if (parts.size < 2) return time
        var hour = parts[0].trim().toInt()
        val minute = parts[1].trim().padStart(2, '0')
        val suffix = if (hour < 12) "ص" else "م"
        hour = hour % 12
        if (hour == 0) hour = 12
        "$hour:$minute $suffix"
    } catch (e: Exception) {
        time
    }
}

@Composable
private fun CompactWidgetContent(period: String, title: String, desc: String, time: String, counterValue: String = "0", counterVisible: Boolean = false, allDone: Boolean = false, rewardLevel: String = "") {
    val primaryGreen = Color(0xFF2D5F3F)
    val accentGreen = Color(0xFF4A9B6A)
    val surfaceGreen = Color(0xFF1C4430)

    val white = ColorProvider(Color.White)
    val whiteAlpha90 = ColorProvider(Color(0xE6FFFFFF))
    val whiteAlpha70 = ColorProvider(Color(0xB3FFFFFF))
    val whiteAlpha30 = ColorProvider(Color(0x4DFFFFFF))
    val goldAccent = ColorProvider(Color(0xFFFFD700))

    Box(
        modifier = GlanceModifier
            .fillMaxSize()
            .background(primaryGreen)
    ) {
        Column(
            modifier = GlanceModifier.fillMaxSize(),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalAlignment = Alignment.Top
        ) {

            Spacer(
                modifier = GlanceModifier
                    .fillMaxWidth()
                    .height(2.dp)
                    .background(goldAccent)
            )

            Column(
                modifier = GlanceModifier
                    .fillMaxSize()
                    .padding(10.dp),
                horizontalAlignment = Alignment.CenterHorizontally,
                verticalAlignment = Alignment.Top
            ) {

                // HEADER
                Row(
                    modifier = GlanceModifier
                        .fillMaxWidth()
                        .background(surfaceGreen)
                        .cornerRadius(12.dp)
                        .padding(horizontal = 12.dp, vertical = 8.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalAlignment = Alignment.CenterHorizontally
                ) {
                    Text("🕌", style = TextStyle(fontSize = 20.sp))
                    Spacer(modifier = GlanceModifier.width(8.dp))
                    Text(
                        text = period,
                        style = TextStyle(
                            color = goldAccent,
                            fontSize = 16.sp,
                            fontWeight = FontWeight.Bold,
                            textAlign = TextAlign.Center
                        )
                    )
                    Spacer(modifier = GlanceModifier.width(8.dp))
                    Text(
                        text = "آخر تحديث",
                        style = TextStyle(
                            color = whiteAlpha30,
                            fontSize = 9.sp,
                            fontWeight = FontWeight.Medium
                        )
                    )
                    Spacer(modifier = GlanceModifier.width(4.dp))
                    Text(
                        text = to12Hour(time),
                        style = TextStyle(
                            color = whiteAlpha70,
                            fontSize = 13.sp,
                            fontWeight = FontWeight.Medium
                        )
                    )
                }

                Spacer(modifier = GlanceModifier.height(10.dp))

                // CONTENT AREA
                if (allDone) {
                    // Completion message when all zikrs are done today
                    Box(
                        modifier = GlanceModifier
                            .fillMaxWidth()
                            .defaultWeight()
                            .background(ColorProvider(Color(0x01000000)))
                            .cornerRadius(14.dp)
                            .clickable(actionRunCallback<LaunchAppCallback>())
                            .padding(8.dp)
                    ) {
                        Box(
                            modifier = GlanceModifier
                                .fillMaxSize()
                                .background(ColorProvider(Color(0x1AFFFFFF)))
                                .cornerRadius(14.dp)
                                .padding(12.dp),
                            contentAlignment = Alignment.Center
                        ) {
                            Text(
                                text = "ما شاء الله، أتممت جميع الأذكار لهذا الوقت 🌿",
                                style = TextStyle(
                                    color = white,
                                    fontSize = 16.sp,
                                    fontWeight = FontWeight.Bold,
                                    textAlign = TextAlign.Center
                                )
                            )
                        }
                    }
                } else {
                    // Normal reward card
                    Box(
                        modifier = GlanceModifier
                            .fillMaxWidth()
                            .defaultWeight()
                            .background(ColorProvider(Color(0x01000000)))
                            .cornerRadius(14.dp)
                            .clickable(actionRunCallback<LaunchAppCallback>())
                            .padding(8.dp)
                    ) {

                        Box(
                            modifier = GlanceModifier
                                .fillMaxSize()
                                .background(ColorProvider(Color(0x1AFFFFFF)))
                                .cornerRadius(14.dp)
                                .padding(12.dp),
                            contentAlignment = Alignment.Center
                        ) {

                            Column(
                                modifier = GlanceModifier.fillMaxSize(),
                                horizontalAlignment = Alignment.CenterHorizontally,
                                verticalAlignment = Alignment.Top
                            ) {

                                Row(
                                    modifier = GlanceModifier.fillMaxWidth(),
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalAlignment = Alignment.Start
                                ) {
                                    if (rewardLevel.isNotEmpty()) {
                                        val isHard = rewardLevel == "صعب"
                                        Box(
                                            modifier = GlanceModifier
                                                .background(
                                                    ColorProvider(if (isHard) Color(0xFFFF9800) else Color(0xFF2196F3))
                                                )
                                                .cornerRadius(8.dp)
                                                .padding(horizontal = 6.dp, vertical = 2.dp),
                                            contentAlignment = Alignment.Center
                                        ) {
                                            Text(
                                                text = rewardLevel,
                                                style = TextStyle(
                                                    color = ColorProvider(Color.White),
                                                    fontSize = 10.sp,
                                                    fontWeight = FontWeight.Bold
                                                )
                                            )
                                        }
                                        Spacer(modifier = GlanceModifier.width(8.dp))
                                    }
                                    Text(
                                        text = title,
                                        modifier = GlanceModifier.defaultWeight(),
                                        style = TextStyle(
                                            color = white,
                                            fontSize = 17.sp,
                                            fontWeight = FontWeight.Bold,
                                            textAlign = if (rewardLevel.isNotEmpty()) TextAlign.Right else TextAlign.Center
                                        )
                                    )
                                }

                                Spacer(modifier = GlanceModifier.height(6.dp))

                                Box(
                                    modifier = GlanceModifier
                                        .fillMaxWidth()
                                        .padding(horizontal = 16.dp)
                                ) {
                                    Spacer(
                                        modifier = GlanceModifier
                                            .fillMaxWidth()
                                            .height(1.5.dp)
                                            .background(whiteAlpha30)
                                    )
                                }

                                Spacer(modifier = GlanceModifier.height(6.dp))

                                val descFontSize = when {
                                    desc.length > 100 -> 14.sp
                                    desc.length > 60 -> 15.sp
                                    desc.length > 30 -> 16.sp
                                    else -> 20.sp
                                }

                                Text(
                                    text = desc,
                                    style = TextStyle(
                                        color = whiteAlpha90,
                                        fontSize = descFontSize,
                                        textAlign = TextAlign.Center,
                                    ),
                                    maxLines = 8
                                )
                            }
                        }
                    }

                }

                Spacer(modifier = GlanceModifier.height(8.dp))

                // FOOTER
                Row(
                    modifier = GlanceModifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically
                ) {

                    if (!allDone && counterVisible) {
                        Box(
                            modifier = GlanceModifier
                                .size(30.dp)
                                .background(accentGreen)
                                .cornerRadius(15.dp)
                                .clickable(actionRunCallback<ResetCounterCallback>())
                                .padding(6.dp),
                            contentAlignment = Alignment.Center
                        ) {
                            Text("↺", style = TextStyle(color = white, fontSize = 15.sp, fontWeight = FontWeight.Bold))
                        }

                        Spacer(modifier = GlanceModifier.width(8.dp))

                        Text(
                            text = counterValue,
                            style = TextStyle(color = white, fontSize = 18.sp, fontWeight = FontWeight.Bold)
                        )

                        Spacer(modifier = GlanceModifier.width(8.dp))

                        Row(
                            modifier = GlanceModifier
                                .height(34.dp)
                                .defaultWeight()
                                .background(accentGreen)
                                .cornerRadius(17.dp)
                                .clickable(actionRunCallback<IncrementCounterCallback>())
                                .padding(horizontal = 14.dp),
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalAlignment = Alignment.CenterHorizontally
                        ) {
                            Text("+١", style = TextStyle(color = white, fontSize = 15.sp, fontWeight = FontWeight.Bold))
                        }
                    }

                    Spacer(modifier = GlanceModifier.defaultWeight())

                    if (!allDone) {
                        // Zikr Done Button
                        Box(
                            modifier = GlanceModifier
                                .height(34.dp)
                                .background(primaryGreen)
                                .cornerRadius(17.dp)
                                .clickable(actionRunCallback<MarkZikrDoneCallback>())
                                .padding(horizontal = 14.dp, vertical = 8.dp),
                            contentAlignment = Alignment.Center
                        ) {
                            Row(
                                verticalAlignment = Alignment.CenterVertically,
                                horizontalAlignment = Alignment.CenterHorizontally
                            ) {
                                Text("✅", style = TextStyle(fontSize = 12.sp))
                                Spacer(modifier = GlanceModifier.width(4.dp))
                                Text(
                                    text = "تم الذكر",
                                    style = TextStyle(
                                        color = white,
                                        fontSize = 12.sp,
                                        fontWeight = FontWeight.Bold
                                    )
                                )
                            }
                        }

                        Spacer(modifier = GlanceModifier.width(8.dp))
                    }

                    Box(
                        modifier = GlanceModifier
                            .height(34.dp)
                            .background(accentGreen)
                            .cornerRadius(17.dp)
                            .clickable(actionRunCallback<RefreshActionCallback>())
                            .padding(horizontal = 14.dp, vertical = 8.dp),
                        contentAlignment = Alignment.Center
                    ) {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalAlignment = Alignment.CenterHorizontally
                        ) {
                            Text("🔄", style = TextStyle(fontSize = 12.sp))
                            Spacer(modifier = GlanceModifier.width(4.dp))
                            Text(
                                text = "تحديث",
                                style = TextStyle(
                                    color = white,
                                    fontSize = 12.sp,
                                    fontWeight = FontWeight.Bold
                                )
                            )
                        }
                    }
                }
            }
        }
    }
}

// Simple callback to launch app
class LaunchAppCallback : ActionCallback {
    override suspend fun onAction(
        context: Context,
        glanceId: GlanceId,
        parameters: ActionParameters
    ) {
        val intent = Intent(context, MainActivity::class.java).apply {
            // Use NEW_TASK only - this allows splash screen to show properly
            flags = Intent.FLAG_ACTIVITY_NEW_TASK
            // Add action to ensure fresh launch
            action = Intent.ACTION_MAIN
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        context.startActivity(intent)
    }
}

class RefreshActionCallback : ActionCallback {
    override suspend fun onAction(
        context: Context,
        glanceId: GlanceId,
        parameters: ActionParameters
    ) {
        val backgroundIntent = HomeWidgetBackgroundIntent.getBroadcast(
            context,
            Uri.parse("homeWidget://refresh")
        )
        backgroundIntent.send()
    }
}

class MarkZikrDoneCallback : ActionCallback {
    override suspend fun onAction(
        context: Context,
        glanceId: GlanceId,
        parameters: ActionParameters
    ) {
        val prefs = context.getSharedPreferences(
            "FlutterSharedPreferences", Context.MODE_PRIVATE
        )
        val currentRewardId = prefs.getString("flutter.current_reward_id", null)
        if (currentRewardId.isNullOrEmpty()) return

        val sdf = java.text.SimpleDateFormat("yyyy-MM-dd", java.util.Locale.US)
        val today = sdf.format(java.util.Date())
        val newEntry = "$currentRewardId|$today"

        // Atomic append under synchronized lock
        synchronized(this) {
            val existing = prefs.getString("flutter.pending_zikr_queue", "") ?: ""
            
            // Avoid duplicate entries for same reward same day
            val alreadyQueued = existing.split(",").any { it.trim() == newEntry }
            if (!alreadyQueued) {
                val updated = if (existing.isEmpty()) newEntry else "$existing,$newEntry"
                prefs.edit()
                    .putString("flutter.pending_zikr_queue", updated)
                    .commit() // commit() not apply() — we need synchronous write
                android.util.Log.d("PrayerWidget", "Queued: $newEntry | Full: $updated")
            } else {
                android.util.Log.d("PrayerWidget", "Skipped duplicate: $newEntry")
            }
        }

        HomeWidgetBackgroundIntent.getBroadcast(
            context,
            Uri.parse("homeWidget://zikr_done")
        ).send()
    }
}

class IncrementCounterCallback : ActionCallback {
    override suspend fun onAction(
        context: Context,
        glanceId: GlanceId,
        parameters: ActionParameters
    ) {
        HomeWidgetBackgroundIntent.getBroadcast(
            context,
            Uri.parse("homeWidget://counter_increment")
        ).send()
    }
}

class ResetCounterCallback : ActionCallback {
    override suspend fun onAction(
        context: Context,
        glanceId: GlanceId,
        parameters: ActionParameters
    ) {
        HomeWidgetBackgroundIntent.getBroadcast(
            context,
            Uri.parse("homeWidget://counter_reset")
        ).send()
    }
}

class PrayerRewardWidgetProvider :
    HomeWidgetGlanceWidgetReceiver<PrayerRewardGlanceWidget>() {
    override val glanceAppWidget = PrayerRewardGlanceWidget()
}