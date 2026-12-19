package com.example.ui.screens

import androidx.compose.animation.core.FastOutSlowInEasing
import androidx.compose.animation.core.RepeatMode
import androidx.compose.animation.core.animateFloat
import androidx.compose.animation.core.infiniteRepeatable
import androidx.compose.animation.core.rememberInfiniteTransition
import androidx.compose.animation.core.tween
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.EditNote
import androidx.compose.material.icons.filled.MusicNote
import androidx.compose.material.icons.filled.School
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.AssistChip
import androidx.compose.material3.AssistChipDefaults
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.scale
import androidx.compose.ui.draw.shadow
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.R
import com.example.ui.MainUiState
import com.example.ui.theme.DostBlue
import com.example.ui.theme.DostCard
import com.example.ui.theme.DostGold
import com.example.ui.theme.DostListeningAccent
import com.example.ui.theme.DostListeningRed
import com.example.ui.theme.DostOrbCenterIdle
import com.example.ui.theme.DostOrbCenterListening
import com.example.ui.theme.DostBg
import com.example.ui.theme.DostPink
import com.example.ui.theme.DostPurple
import com.example.ui.theme.DostTextMuted
import com.example.ui.theme.DostTextPrimary
import com.example.ui.theme.DostTextSecondary
import java.util.Calendar

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.widthIn
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.drawscope.rotate

@Composable
fun HomeTab(
    state: MainUiState,
    onMicClick: () -> Unit,
    onMusicClick: () -> Unit,
    onStudyClick: () -> Unit,
    onJournalClick: () -> Unit,
    onCitySave: (String) -> Unit,
    onOpenSettings: () -> Unit,
    onQuickCommand: (String) -> Unit,
    onCameraClick: () -> Unit,
    onGalleryClick: () -> Unit
) {
    val lang = state.currentLang
    var showCityDialog by remember { mutableStateOf(false) }

    val cal = remember { Calendar.getInstance() }
    val daysEn = remember { listOf("Sun", "Mon", "Tue", "Wed", "Thu", "Fri", "Sat") }
    val monthsEn = remember {
        listOf("Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec")
    }
    val dayNum = cal.get(Calendar.DAY_OF_MONTH).toString()
    val dayLabel = "${daysEn[cal.get(Calendar.DAY_OF_WEEK) - 1]}, ${monthsEn[cal.get(Calendar.MONTH)]}"

    Box(modifier = Modifier.fillMaxSize(), contentAlignment = Alignment.TopCenter) {
        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .widthIn(max = 600.dp),
            contentPadding = PaddingValues(start = 18.dp, end = 18.dp, top = 12.dp, bottom = 112.dp),
            verticalArrangement = Arrangement.spacedBy(16.dp)
        ) {
            item {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.Top
                ) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text(
                            text = state.greeting,
                            fontSize = 18.sp,
                            color = DostTextSecondary
                        )
                        Text(
                            text = state.prefs.userName,
                            fontSize = 36.sp,
                            fontWeight = FontWeight.Bold,
                            color = DostTextPrimary,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis
                        )
                        Spacer(modifier = Modifier.height(4.dp))
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(6.dp),
                            modifier = Modifier
                                .clip(RoundedCornerShape(99.dp))
                                .background(DostBlue.copy(alpha = 0.14f))
                                .border(1.dp, DostBlue.copy(alpha = 0.35f), RoundedCornerShape(99.dp))
                                .padding(horizontal = 10.dp, vertical = 4.dp)
                        ) {
                            Box(
                                modifier = Modifier
                                    .size(7.dp)
                                    .clip(CircleShape)
                                    .background(if (state.listening) DostListeningAccent else DostGold)
                            )
                            Text(
                                text = if (state.listening) lang.t("listening") else "${state.prefs.assistantName} · v3.4.0",
                                color = DostTextPrimary,
                                fontSize = 12.sp,
                                fontWeight = FontWeight.Medium
                            )
                        }
                    }
                    Spacer(modifier = Modifier.width(12.dp))
                    Column(
                        modifier = Modifier
                            .clip(RoundedCornerShape(20.dp))
                            .background(
                                Brush.linearGradient(
                                    listOf(DostCard, DostCard.copy(alpha = 0.72f))
                                )
                            )
                            .border(1.dp, DostBlue.copy(alpha = 0.38f), RoundedCornerShape(20.dp))
                            .padding(horizontal = 16.dp, vertical = 10.dp),
                        horizontalAlignment = Alignment.CenterHorizontally
                    ) {
                        Text(
                            text = "🔋 ${state.batteryText}",
                            fontSize = 18.sp,
                            fontWeight = FontWeight.Bold,
                            color = DostTextPrimary
                        )
                        Text(
                            text = lang.t("battery"),
                            fontSize = 11.sp,
                            color = DostTextMuted
                        )
                    }
                }
            }

            item {
                Spacer(modifier = Modifier.height(4.dp))
                Box(
                    modifier = Modifier.fillMaxWidth(),
                    contentAlignment = Alignment.Center
                ) {
                    VoiceOrb(
                        assistantName = state.prefs.assistantName,
                        listening = state.listening,
                        speaking = state.speaking,
                        thinking = state.thinking,
                        statusText = when {
                            state.thinking -> lang.t("thinking")
                            state.listening -> lang.t("listening")
                            state.speaking -> lang.t("speaking")
                            else -> lang.t("howHelp")
                        },
                        onClick = onMicClick
                    )
                }
            }

            if (state.partialText.isNotEmpty()) {
                item {
                    Text(
                        text = state.partialText,
                        textAlign = TextAlign.Center,
                        color = DostGold,
                        fontSize = 16.sp,
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(14.dp))
                            .background(DostGold.copy(alpha = 0.1f))
                            .padding(horizontal = 14.dp, vertical = 8.dp)
                    )
                }
            }

            state.messages.lastOrNull()?.let { last ->
                item {
                    Text(
                        text = last.text,
                        textAlign = TextAlign.Center,
                        maxLines = 3,
                        overflow = TextOverflow.Ellipsis,
                        color = DostTextPrimary,
                        fontSize = 15.sp,
                        lineHeight = 25.sp,
                        modifier = Modifier
                            .fillMaxWidth()
                            .clip(RoundedCornerShape(18.dp))
                            .background(DostCard.copy(alpha = 0.65f))
                            .border(1.dp, DostBlue.copy(alpha = 0.2f), RoundedCornerShape(18.dp))
                            .padding(horizontal = 16.dp, vertical = 12.dp)
                    )
                }
            }

            item {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    QuickActionButton(
                        icon = Icons.Filled.MusicNote,
                        label = lang.t("music"),
                        onClick = onMusicClick,
                        modifier = Modifier
                            .weight(1f)
                            .testTag("quick_music_button")
                    )
                    QuickActionButton(
                        icon = Icons.Filled.School,
                        label = lang.t("study"),
                        onClick = onStudyClick,
                        modifier = Modifier
                            .weight(1f)
                            .testTag("quick_study_button")
                    )
                    QuickActionButton(
                        icon = Icons.Filled.EditNote,
                        label = lang.t("journal"),
                        onClick = onJournalClick,
                        modifier = Modifier
                            .weight(1f)
                            .testTag("quick_journal_button")
                    )
                }
            }

            item {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    DashboardInfoCard(
                        title = "☁️ ${lang.t("weather")}",
                        big = state.weatherText,
                        small = state.prefs.weatherCity.ifEmpty { "شہر چنیں" },
                        onClick = { showCityDialog = true },
                        modifier = Modifier
                            .weight(1f)
                            .testTag("weather_info_card")
                    )
                    DashboardInfoCard(
                        title = "📅 ${lang.t("today")}",
                        big = dayNum,
                        small = dayLabel,
                        onClick = null,
                        modifier = Modifier.weight(1f)
                    )
                    DashboardInfoCard(
                        title = "💙 ${lang.t("mood")}",
                        big = if (lang.code == "ur") "مددگار" else "Ready",
                        small = lang.native,
                        onClick = onOpenSettings,
                        modifier = Modifier
                            .weight(1f)
                            .testTag("language_info_card")
                    )
                }
            }

            item {
                Row(
                    modifier = Modifier
                        .fillMaxWidth()
                        .horizontalScroll(rememberScrollState()),
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    QuickCommandChip("😄 لطیفہ") { onQuickCommand("لطیفہ سناؤ") }
                    QuickCommandChip("📖 آیت") { onQuickCommand("آیت سناؤ") }
                    QuickCommandChip("🕐 وقت") { onQuickCommand("وقت کیا ہے") }
                    QuickCommandChip("📷 کیمرہ", onCameraClick)
                    QuickCommandChip("🖼️ گیلری", onGalleryClick)
                }
            }
        }
    }

    if (showCityDialog) {
        CityPickerDialog(
            currentCity = state.prefs.weatherCity,
            onDismiss = { showCityDialog = false },
            onSave = { city ->
                showCityDialog = false
                onCitySave(city)
            }
        )
    }
}

@Composable
private fun VoiceOrb(
    assistantName: String,
    listening: Boolean,
    speaking: Boolean,
    thinking: Boolean,
    statusText: String,
    onClick: () -> Unit
) {
    val active = listening || speaking || thinking
    val infiniteTransition = rememberInfiniteTransition(label = "orb_pulse")
    val pulse by infiniteTransition.animateFloat(
        initialValue = 0f,
        targetValue = 1f,
        animationSpec = infiniteRepeatable(
            animation = tween(900, easing = FastOutSlowInEasing),
            repeatMode = RepeatMode.Reverse
        ),
        label = "pulse_value"
    )
    val orbitAngle by infiniteTransition.animateFloat(
        initialValue = 0f,
        targetValue = 360f,
        animationSpec = infiniteRepeatable(
            animation = tween(if (active) 2400 else 8000),
            repeatMode = RepeatMode.Restart
        ),
        label = "orbit_angle"
    )
    val scale = if (active) 1f + pulse * 0.05f else 1f
    val borderColor = if (listening) DostListeningAccent else DostBlue
    val glowColor = if (listening) DostListeningRed else DostBlue
    val orbCd = stringResource(R.string.cd_mic_orb)

    Box(
        modifier = Modifier
            .size(258.dp)
            .semantics { contentDescription = orbCd }
            .testTag("voice_orb_button")
            .clickable(onClick = onClick),
        contentAlignment = Alignment.Center
    ) {
        Canvas(modifier = Modifier.fillMaxSize()) {
            val haloColor = glowColor.copy(alpha = if (active) 0.24f + pulse * 0.14f else 0.10f)
            drawCircle(
                color = haloColor,
                radius = size.minDimension / 2f
            )
            val arcInset = 6.dp.toPx()
            val arcSize = Size(size.width - arcInset * 2, size.height - arcInset * 2)
            rotate(degrees = orbitAngle) {
                drawArc(
                    brush = Brush.sweepGradient(
                        colors = listOf(
                            Color.Transparent,
                            borderColor.copy(alpha = 0.85f),
                            DostPurple.copy(alpha = 0.75f),
                            Color.Transparent
                        )
                    ),
                    startAngle = 0f,
                    sweepAngle = 220f,
                    useCenter = false,
                    topLeft = Offset(arcInset, arcInset),
                    size = arcSize,
                    style = Stroke(width = 3.dp.toPx(), cap = StrokeCap.Round)
                )
            }
        }
        Box(
            modifier = Modifier
                .scale(scale)
                .size(226.dp)
                .shadow(
                    elevation = if (active) 34.dp else 18.dp,
                    shape = CircleShape,
                    ambientColor = glowColor,
                    spotColor = glowColor
                )
                .clip(CircleShape)
                .background(
                    Brush.radialGradient(
                        colors = listOf(
                            if (listening) DostOrbCenterListening else DostOrbCenterIdle,
                            DostBg
                        )
                    )
                )
                .border(2.5.dp, borderColor.copy(alpha = 0.85f), CircleShape),
            contentAlignment = Alignment.Center
        ) {
            Column(
                horizontalAlignment = Alignment.CenterHorizontally,
                modifier = Modifier.padding(horizontal = 16.dp)
            ) {
                Text(
                    text = "AI ASSISTANT",
                    fontSize = 11.sp,
                    letterSpacing = 2.5.sp,
                    color = DostTextMuted
                )
                Spacer(modifier = Modifier.height(6.dp))
                Text(
                    text = assistantName,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    style = TextStyle(
                        fontSize = 42.sp,
                        fontWeight = FontWeight.Bold,
                        brush = Brush.linearGradient(listOf(DostBlue, DostPurple, DostPink))
                    )
                )
                Spacer(modifier = Modifier.height(10.dp))
                Row(
                    horizontalArrangement = Arrangement.spacedBy(4.dp),
                    verticalAlignment = Alignment.CenterVertically,
                    modifier = Modifier.height(32.dp)
                ) {
                    for (i in 0 until 13) {
                        val h = if (active) {
                            (8f + ((i * 7) % 18) * (0.5f + pulse)).dp
                        } else {
                            (6f + (i % 3) * 3).dp
                        }
                        Box(
                            modifier = Modifier
                                .width(3.dp)
                                .height(h)
                                .clip(RoundedCornerShape(2.dp))
                                .background(if (listening) DostListeningAccent else DostBlue)
                        )
                    }
                }
                Spacer(modifier = Modifier.height(10.dp))
                Text(
                    text = statusText,
                    fontSize = 13.sp,
                    color = DostTextSecondary,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    textAlign = TextAlign.Center
                )
            }
        }
    }
}

@Composable
private fun QuickActionButton(
    icon: ImageVector,
    label: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    OutlinedButton(
        onClick = onClick,
        modifier = modifier.heightIn(min = 48.dp),
        shape = RoundedCornerShape(28.dp),
        border = BorderStroke(1.dp, DostBlue.copy(alpha = 0.5f)),
        colors = ButtonDefaults.outlinedButtonColors(
            containerColor = DostCard,
            contentColor = Color.White
        ),
        contentPadding = PaddingValues(horizontal = 8.dp, vertical = 12.dp)
    ) {
        Icon(imageVector = icon, contentDescription = null, modifier = Modifier.size(18.dp))
        Spacer(modifier = Modifier.width(6.dp))
        Text(text = label, fontSize = 13.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
    }
}

@Composable
private fun DashboardInfoCard(
    title: String,
    big: String,
    small: String,
    onClick: (() -> Unit)?,
    modifier: Modifier = Modifier
) {
    val cardMod = modifier
        .clip(RoundedCornerShape(20.dp))
        .background(DostCard)
        .border(1.dp, DostBlue.copy(alpha = 0.35f), RoundedCornerShape(20.dp))
        .let { if (onClick != null) it.clickable(onClick = onClick) else it }
        .padding(14.dp)

    Column(modifier = cardMod) {
        Text(
            text = title,
            fontSize = 12.sp,
            color = DostTextMuted,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis
        )
        Spacer(modifier = Modifier.height(6.dp))
        Text(
            text = big,
            fontSize = 20.sp,
            fontWeight = FontWeight.Bold,
            color = DostTextPrimary,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis
        )
        Text(
            text = small,
            fontSize = 12.sp,
            color = DostTextMuted,
            maxLines = 1,
            overflow = TextOverflow.Ellipsis
        )
    }
}

@Composable
private fun QuickCommandChip(
    label: String,
    onClick: () -> Unit
) {
    AssistChip(
        onClick = onClick,
        label = { Text(label, fontSize = 14.sp, color = DostTextPrimary) },
        modifier = Modifier.heightIn(min = 48.dp),
        colors = AssistChipDefaults.assistChipColors(containerColor = DostCard),
        border = BorderStroke(1.dp, DostGold)
    )
}

@Composable
private fun CityPickerDialog(
    currentCity: String,
    onDismiss: () -> Unit,
    onSave: (String) -> Unit
) {
    var city by remember { mutableStateOf(currentCity) }
    AlertDialog(
        onDismissRequest = onDismiss,
        containerColor = DostCard,
        title = { Text("اپنا شہر لکھیں", color = DostTextPrimary) },
        text = {
            OutlinedTextField(
                value = city,
                onValueChange = { city = it },
                singleLine = true,
                placeholder = { Text("مثلاً Lahore") },
                modifier = Modifier
                    .fillMaxWidth()
                    .testTag("weather_city_input")
            )
        },
        dismissButton = {
            TextButton(onClick = onDismiss) { Text("نہیں") }
        },
        confirmButton = {
            Button(
                onClick = { if (city.trim().isNotEmpty()) onSave(city) },
                colors = ButtonDefaults.buttonColors(containerColor = DostBlue)
            ) {
                Text("محفوظ کریں", color = Color.White)
            }
        }
    )
}
