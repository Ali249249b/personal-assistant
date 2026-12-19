package com.example.ui.screens

import androidx.activity.compose.BackHandler
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.ArrowBack
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.Circle
import androidx.compose.material.icons.filled.Language
import androidx.compose.material.icons.filled.Visibility
import androidx.compose.material.icons.filled.VisibilityOff
import androidx.compose.material.icons.filled.VolumeUp
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FilterChip
import androidx.compose.material3.FilterChipDefaults
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Slider
import androidx.compose.material3.SliderDefaults
import androidx.compose.material3.SnackbarHost
import androidx.compose.material3.SnackbarHostState
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.PasswordVisualTransformation
import androidx.compose.ui.text.input.VisualTransformation
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.example.R
import com.example.data.AppLang
import com.example.data.AppLanguages
import com.example.data.voicePresets
import com.example.ui.MainUiState
import com.example.ui.theme.DostBg
import com.example.ui.theme.DostBlue
import com.example.ui.theme.DostCard
import com.example.ui.theme.DostGold
import com.example.ui.theme.DostNavy
import com.example.ui.theme.DostTextMuted
import com.example.ui.theme.DostTextPrimary
import com.example.ui.theme.DostTextSecondary
import kotlinx.coroutines.launch

@OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)
@Composable
fun SettingsScreen(
    state: MainUiState,
    onBack: () -> Unit,
    onSelectLanguage: (String) -> Unit,
    onSaveGeminiKey: (String) -> Unit,
    onSaveVoice: (String, Float, Float, Boolean) -> Unit,
    onTestVoice: () -> Unit,
    onToggleOnlineVoice: (Boolean) -> Unit,
    onToggleBackgroundService: (Boolean) -> Unit
) {
    BackHandler(onBack = onBack)

    val prefs = state.prefs
    val currentLang = state.currentLang
    val snackbarHostState = remember { SnackbarHostState() }
    val scope = rememberCoroutineScope()

    var keyText by remember { mutableStateOf(prefs.geminiKey) }
    var showKey by remember { mutableStateOf(false) }
    var pitch by remember { mutableFloatStateOf(prefs.voicePitch) }
    var rate by remember { mutableFloatStateOf(prefs.voiceRate) }
    var showLanguageDialog by remember { mutableStateOf(false) }

    LaunchedEffect(prefs.geminiKey) {
        if (keyText.isEmpty() && prefs.geminiKey.isNotEmpty()) keyText = prefs.geminiKey
    }
    LaunchedEffect(prefs.voicePitch) { pitch = prefs.voicePitch }
    LaunchedEffect(prefs.voiceRate) { rate = prefs.voiceRate }

    Scaffold(
        containerColor = DostBg,
        snackbarHost = { SnackbarHost(snackbarHostState) },
        topBar = {
            TopAppBar(
                title = { Text("سیٹنگز", color = Color.White, fontWeight = FontWeight.Bold) },
                navigationIcon = {
                    IconButton(onClick = onBack) {
                        Icon(
                            imageVector = Icons.AutoMirrored.Filled.ArrowBack,
                            contentDescription = stringResource(R.string.cd_back),
                            tint = Color.White
                        )
                    }
                },
                colors = TopAppBarDefaults.topAppBarColors(containerColor = DostNavy)
            )
        }
    ) { padding ->
        LazyColumn(
            modifier = Modifier
                .fillMaxSize()
                .padding(padding)
                .navigationBarsPadding(),
            contentPadding = PaddingValues(18.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            item {
                SectionTitle("🌍 زبان چنیں (32 زبانیں)")
                Spacer(modifier = Modifier.height(6.dp))
                Text(
                    "زبان بدلنے سے انٹرفیس، سننا، بولنا اور Gemini کا جواب اسی زبان میں ہو جائے گا۔ پسند فون میں محفوظ رہے گی۔",
                    color = DostTextSecondary,
                    fontSize = 15.sp,
                    lineHeight = 24.sp
                )
                Spacer(modifier = Modifier.height(10.dp))
                OutlinedButton(
                    onClick = { showLanguageDialog = true },
                    modifier = Modifier
                        .fillMaxWidth()
                        .heightIn(min = 52.dp)
                        .testTag("settings_language_button"),
                    shape = RoundedCornerShape(14.dp)
                ) {
                    Icon(Icons.Filled.Language, contentDescription = null, tint = DostGold)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("${currentLang.native} · ${currentLang.english}", fontSize = 17.sp, color = DostTextPrimary)
                }
            }

            item {
                Spacer(modifier = Modifier.height(12.dp))
                SectionTitle("🔑 ذہین جواب، کیمرہ نظر اور خوبصورت آواز (اختیاری، بالکل مفت)")
                Spacer(modifier = Modifier.height(6.dp))
                Text(
                    "بغیر key کے بھی ایپ پوری چلتی ہے اور خوبصورت اردو آواز بھی آتی ہے۔ ذہین گفتگو اور تصویر دیکھنے کے لیے مفت Gemini key لگائیں:\n" +
                        "1) براؤزر میں aistudio.google.com کھولیں\n" +
                        "2) اپنے Google اکاؤنٹ سے لاگ اِن کریں\n" +
                        "3) \"Get API key\" دبائیں، پھر \"Create API key\"\n" +
                        "4) key کاپی کر کے نیچے خانے میں پیسٹ کریں اور محفوظ کریں\n" +
                        "key صرف آپ کے فون میں رہتی ہے، کسی کو نہ بھیجیں۔",
                    color = DostTextSecondary,
                    fontSize = 15.sp,
                    lineHeight = 25.sp
                )
                Spacer(modifier = Modifier.height(10.dp))
                CompositionLocalProvider(LocalLayoutDirection provides LayoutDirection.Ltr) {
                    OutlinedTextField(
                        value = keyText,
                        onValueChange = { keyText = it },
                        label = { Text("Gemini API key") },
                        singleLine = true,
                        visualTransformation = if (showKey) VisualTransformation.None else PasswordVisualTransformation(),
                        trailingIcon = {
                            IconButton(onClick = { showKey = !showKey }) {
                                Icon(
                                    imageVector = if (showKey) Icons.Filled.VisibilityOff else Icons.Filled.Visibility,
                                    contentDescription = stringResource(R.string.cd_toggle_key_visibility)
                                )
                            }
                        },
                        modifier = Modifier
                            .fillMaxWidth()
                            .testTag("settings_gemini_key_input")
                    )
                }
                Spacer(modifier = Modifier.height(10.dp))
                Button(
                    onClick = {
                        onSaveGeminiKey(keyText)
                        scope.launch { snackbarHostState.showSnackbar("key محفوظ ہو گئی") }
                    },
                    colors = ButtonDefaults.buttonColors(containerColor = DostBlue),
                    modifier = Modifier
                        .fillMaxWidth()
                        .height(50.dp)
                        .testTag("settings_save_key_button")
                ) {
                    Text("key محفوظ کریں", fontSize = 17.sp, color = Color.White)
                }
            }

            item {
                Spacer(modifier = Modifier.height(12.dp))
                SectionTitle("🎙️ دوست کی آواز چنیں")
                Spacer(modifier = Modifier.height(8.dp))
                FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
                    voicePresets.forEach { preset ->
                        val selected = prefs.voiceName == preset.name
                        FilterChip(
                            selected = selected,
                            onClick = {
                                pitch = preset.pitch
                                rate = preset.rate
                                onSaveVoice(preset.name, preset.pitch, preset.rate, true)
                            },
                            label = { Text(preset.name, fontSize = 15.sp) },
                            colors = FilterChipDefaults.filterChipColors(
                                selectedContainerColor = DostGold,
                                selectedLabelColor = Color.Black,
                                containerColor = DostCard,
                                labelColor = DostTextPrimary
                            )
                        )
                    }
                }
                Spacer(modifier = Modifier.height(8.dp))
                Text("آواز کی اونچائی: ${"%.2f".format(pitch)}", color = DostTextPrimary)
                Slider(
                    value = pitch,
                    onValueChange = { pitch = it },
                    valueRange = 0.5f..1.8f,
                    onValueChangeFinished = { onSaveVoice(prefs.voiceName, pitch, rate, false) },
                    colors = SliderDefaults.colors(thumbColor = DostGold, activeTrackColor = DostGold)
                )
                Text("بولنے کی رفتار: ${"%.2f".format(rate)}", color = DostTextPrimary)
                Slider(
                    value = rate,
                    onValueChange = { rate = it },
                    valueRange = 0.3f..0.8f,
                    onValueChangeFinished = { onSaveVoice(prefs.voiceName, pitch, rate, false) },
                    colors = SliderDefaults.colors(thumbColor = DostGold, activeTrackColor = DostGold)
                )
                OutlinedButton(
                    onClick = onTestVoice,
                    modifier = Modifier
                        .heightIn(min = 48.dp)
                        .testTag("settings_test_voice_button")
                ) {
                    Icon(Icons.Filled.VolumeUp, contentDescription = null, tint = DostGold)
                    Spacer(modifier = Modifier.width(8.dp))
                    Text("آواز آزمائیں", fontSize = 16.sp, color = DostTextPrimary)
                }
                if (state.voiceStatus.isNotEmpty()) {
                    Spacer(modifier = Modifier.height(8.dp))
                    Text(state.voiceStatus, color = DostGold, fontSize = 15.sp, lineHeight = 24.sp)
                }
            }

            item {
                Spacer(modifier = Modifier.height(8.dp))
                SettingsSwitchCard(
                    title = "🌐 Online Khoobsurat Aawaz",
                    subtitle = "آن ہو تو Microsoft کی مفت پاکستانی اردو آواز آئے گی (عظمیٰ/اسد)، اس کے لیے کوئی key نہیں چاہیے۔ صرف جواب کا متن آواز بننے کے لیے Microsoft کو جاتا ہے؛ آپ کے نوٹس فون میں ہی رہتے ہیں۔ یہ آواز نہ آئے تو Gemini key والی آواز، پھر پرانی آن لائن آواز، اور آخر میں فون والی آواز چلے گی۔",
                    checked = prefs.onlineVoice,
                    onCheckedChange = onToggleOnlineVoice
                )
            }

            item {
                SettingsSwitchCard(
                    title = "🔋 Background mein chalao",
                    subtitle = "آن ہو تو ایپ بند یا چھوٹی کرنے پر بھی دوست چلتا رہے گا اور نوٹیفکیشن میں ”دوست سن رہا ہے“ نظر آئے گا۔ اس سے بیٹری کچھ زیادہ لگے گی۔",
                    checked = prefs.bgService,
                    onCheckedChange = onToggleBackgroundService
                )
            }

            item {
                Spacer(modifier = Modifier.height(10.dp))
                SectionTitle("🔒 آپ کا ڈیٹا، صرف آپ کے فون میں")
                Spacer(modifier = Modifier.height(6.dp))
                Text(
                    "یہ ایپ صرف آپ کے موبائل میں رہتی ہے۔ ہمارا کوئی سرور نہیں، کوئی ٹریکنگ نہیں، اور آپ کا کوئی ڈیٹا کہیں اپ لوڈ نہیں ہوتا۔ آپ کے نوٹس، یاد دہانیاں، سیٹنگز اور Gemini key — سب صرف آپ کے فون کی اپنی میموری میں محفوظ رہتے ہیں۔\n\n" +
                        "صرف ایک بات واضح رہے: جب آپ خود Gemini سے سوال پوچھیں یا تصویر دکھائیں تو وہ سوال یا تصویر Google Gemini کو جاتی ہے، اور خوبصورت آواز کے لیے صرف جواب کا متن Microsoft کو جاتا ہے۔ key صرف فون میں رہتی ہے۔ اگر آپ key نہ لگائیں اور آن لائن آواز بند رکھیں تو ایپ مکمل آف لائن چلتی ہے اور آپ کا ڈیٹا فون سے باہر بالکل نہیں جاتا۔",
                    color = DostTextSecondary,
                    fontSize = 15.sp,
                    lineHeight = 24.sp
                )
            }

            item {
                Spacer(modifier = Modifier.height(10.dp))
                SectionTitle("🗣️ آواز کی کمانڈز")
                Spacer(modifier = Modifier.height(6.dp))
                Text(
                    "• کچھ بھی پوچھیں (key ہو تو ذہین جواب)\n" +
                        "• تصویر دیکھو / یہ کیا ہے؟ (کیمرہ کھلے گا)\n" +
                        "• وقت کیا ہے؟ / آج کی تاریخ\n" +
                        "• لطیفہ سناؤ / آیت سناؤ / حدیث سناؤ / قول سناؤ\n" +
                        "• پانچ جمع تین کتنے ہوئے؟\n" +
                        "• نوٹ لکھو کہ… / میرے نوٹس بتاؤ / نوٹ مٹاؤ\n" +
                        "• یاد دہانی لگاؤ کہ… / میری یاد دہانیاں بتاؤ\n" +
                        "• تلاش کرو … (گوگل کھلے گا)\n" +
                        "• یوٹیوب کھولو / واٹس ایپ کھولو / فیس بک کھولو\n" +
                        "• کال کرو 0300… / پیغام بھیجو",
                    color = DostTextSecondary,
                    fontSize = 15.sp,
                    lineHeight = 26.sp
                )
                Spacer(modifier = Modifier.height(18.dp))
            }
        }
    }

    if (showLanguageDialog) {
        LanguagePickerDialog(
            selectedCode = prefs.appLanguage,
            onDismiss = { showLanguageDialog = false },
            onSelect = { lang ->
                showLanguageDialog = false
                onSelectLanguage(lang.code)
            }
        )
    }
}

@Composable
private fun SectionTitle(text: String) {
    Text(
        text = text,
        fontSize = 19.sp,
        fontWeight = FontWeight.Bold,
        color = DostGold
    )
}

@Composable
private fun SettingsSwitchCard(
    title: String,
    subtitle: String,
    checked: Boolean,
    onCheckedChange: (Boolean) -> Unit
) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .background(DostCard, RoundedCornerShape(16.dp))
            .padding(14.dp),
        verticalAlignment = Alignment.Top
    ) {
        Column(modifier = Modifier.weight(1f)) {
            Text(title, fontSize = 16.sp, fontWeight = FontWeight.Bold, color = DostTextPrimary)
            Spacer(modifier = Modifier.height(4.dp))
            Text(subtitle, fontSize = 13.5.sp, color = DostTextSecondary, lineHeight = 22.sp)
        }
        Spacer(modifier = Modifier.width(12.dp))
        Switch(
            checked = checked,
            onCheckedChange = onCheckedChange,
            colors = SwitchDefaults.colors(checkedTrackColor = DostGold, checkedThumbColor = Color.Black)
        )
    }
}

@Composable
private fun LanguagePickerDialog(
    selectedCode: String,
    onDismiss: () -> Unit,
    onSelect: (AppLang) -> Unit
) {
    var query by remember { mutableStateOf("") }
    val filtered = remember(query) {
        val q = query.trim().lowercase()
        if (q.isEmpty()) AppLanguages.all
        else AppLanguages.all.filter {
            it.native.lowercase().contains(q) ||
                it.english.lowercase().contains(q) ||
                it.code.lowercase().contains(q)
        }
    }
    AlertDialog(
        onDismissRequest = onDismiss,
        containerColor = DostCard,
        title = { Text("🌍 زبان چنیں", color = DostTextPrimary) },
        text = {
            Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                OutlinedTextField(
                    value = query,
                    onValueChange = { query = it },
                    singleLine = true,
                    placeholder = { Text("Search language…") },
                    modifier = Modifier
                        .fillMaxWidth()
                        .testTag("language_search_input")
                )
                LazyColumn(modifier = Modifier.height(360.dp)) {
                    items(filtered, key = { it.code }) { lang ->
                        val selected = lang.code == selectedCode
                        Row(
                            modifier = Modifier
                                .fillMaxWidth()
                                .heightIn(min = 56.dp)
                                .clickable { onSelect(lang) }
                                .padding(horizontal = 8.dp, vertical = 6.dp),
                            verticalAlignment = Alignment.CenterVertically
                        ) {
                            Icon(
                                imageVector = if (selected) Icons.Filled.CheckCircle else Icons.Filled.Circle,
                                contentDescription = null,
                                tint = if (selected) DostGold else DostTextMuted.copy(alpha = 0.4f)
                            )
                            Spacer(modifier = Modifier.width(12.dp))
                            Column {
                                Text(lang.native, fontSize = 17.sp, color = DostTextPrimary)
                                Text(lang.english, fontSize = 13.sp, color = DostTextMuted)
                            }
                        }
                    }
                }
            }
        },
        confirmButton = {
            OutlinedButton(onClick = onDismiss) { Text("بند کریں") }
        }
    )
}
