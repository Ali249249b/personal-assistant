package com.example

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.net.Uri
import android.os.Build
import android.os.Bundle
import androidx.activity.ComponentActivity
import androidx.activity.compose.BackHandler
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.PickVisualMediaRequest
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.filled.CenterFocusStrong
import androidx.compose.material.icons.filled.ChatBubbleOutline
import androidx.compose.material.icons.filled.Home
import androidx.compose.material.icons.filled.Language
import androidx.compose.material.icons.filled.Menu
import androidx.compose.material.icons.filled.Mic
import androidx.compose.material.icons.filled.Psychology
import androidx.compose.material.icons.filled.Settings
import androidx.compose.material.icons.filled.Stop
import androidx.compose.material3.DrawerValue
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.FloatingActionButton
import androidx.compose.material3.Icon
import androidx.compose.material3.IconButton
import androidx.compose.material3.ModalDrawerSheet
import androidx.compose.material3.ModalNavigationDrawer
import androidx.compose.material3.Scaffold
import androidx.compose.material3.Text
import androidx.compose.material3.TopAppBar
import androidx.compose.material3.TopAppBarDefaults
import androidx.compose.material3.rememberDrawerState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberCoroutineScope
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalLayoutDirection
import androidx.compose.ui.platform.testTag
import androidx.compose.ui.res.stringResource
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.LayoutDirection
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import androidx.lifecycle.viewmodel.compose.viewModel
import com.example.ui.MainUiState
import com.example.ui.MainViewModel
import com.example.ui.screens.ChatTab
import com.example.ui.screens.HomeTab
import com.example.ui.screens.IdentitySetupScreen
import com.example.ui.screens.NotesTab
import com.example.ui.screens.PermissionsOnboardingScreen
import com.example.ui.screens.PrivacyOnboardingScreen
import com.example.ui.screens.ScanTab
import com.example.ui.screens.SettingsScreen
import com.example.ui.screens.SplashScreen
import com.example.ui.theme.DostBg
import com.example.ui.theme.DostBlue
import com.example.ui.theme.DostBottomBar
import com.example.ui.theme.DostCard
import com.example.ui.theme.DostListeningRed
import com.example.ui.theme.DostTextMuted
import com.example.ui.theme.DostTextPrimary
import com.example.ui.theme.DostTheme
import com.example.ui.theme.DostTopGradient
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.ByteArrayOutputStream
import java.io.File

private sealed interface AppRoute {
    data object Splash : AppRoute
    data object Permissions : AppRoute
    data object Privacy : AppRoute
    data object Identity : AppRoute
    data object Home : AppRoute
    data object Settings : AppRoute
}

class MainActivity : ComponentActivity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            DostTheme {
                DostRootApp()
            }
        }
    }
}

@Composable
private fun DostRootApp(vm: MainViewModel = viewModel()) {
    val context = LocalContext.current
    val scope = rememberCoroutineScope()
    val state by vm.state.collectAsStateWithLifecycle()
    val pendingUrl by vm.pendingUrl.collectAsStateWithLifecycle()
    val cameraTrigger by vm.requestCameraTrigger.collectAsStateWithLifecycle()

    var route by remember { mutableStateOf<AppRoute>(AppRoute.Splash) }
    var tempPhotoUri by remember { mutableStateOf<Uri?>(null) }

    // Open external URLs (YouTube, WhatsApp, Google Search, tel:, sms:)
    LaunchedEffect(pendingUrl) {
        val url = pendingUrl ?: return@LaunchedEffect
        runCatching {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url)).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            context.startActivity(intent)
        }
        vm.consumePendingUrl()
    }

    // Audio permission launcher
    val micPermissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { granted ->
        if (granted) vm.toggleListening() else vm.onMicPermissionDenied()
    }

    fun requestMicAndListen() {
        val granted = ContextCompat.checkSelfPermission(
            context, Manifest.permission.RECORD_AUDIO
        ) == PackageManager.PERMISSION_GRANTED
        if (granted) vm.toggleListening() else micPermissionLauncher.launch(Manifest.permission.RECORD_AUDIO)
    }

    // Camera capture launcher (via FileProvider)
    val cameraLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.TakePicture()
    ) { success ->
        val uri = tempPhotoUri
        if (success && uri != null) {
            scope.launch {
                val compressed = compressImageUri(context, uri)
                if (compressed != null) vm.analyzeImage(compressed.first, compressed.second)
            }
        }
    }

    fun launchCameraIntent() {
        runCatching {
            val dir = File(context.cacheDir, "camera").apply { mkdirs() }
            val file = File(dir, "scan_${System.currentTimeMillis()}.jpg")
            val uri = FileProvider.getUriForFile(context, "${context.packageName}.fileprovider", file)
            tempPhotoUri = uri
            cameraLauncher.launch(uri)
        }
    }

    val cameraPermissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { granted ->
        if (granted) launchCameraIntent() else vm.onCameraPermissionDenied()
    }

    fun requestCameraAndCapture() {
        val granted = ContextCompat.checkSelfPermission(
            context, Manifest.permission.CAMERA
        ) == PackageManager.PERMISSION_GRANTED
        if (granted) launchCameraIntent() else cameraPermissionLauncher.launch(Manifest.permission.CAMERA)
    }

    // React to voice camera command
    LaunchedEffect(cameraTrigger) {
        if (cameraTrigger > 0) requestCameraAndCapture()
    }

    // Zero-permission Android Photo Picker
    val photoPickerLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.PickVisualMedia()
    ) { uri ->
        if (uri != null) {
            scope.launch {
                val compressed = compressImageUri(context, uri)
                if (compressed != null) vm.analyzeImage(compressed.first, compressed.second)
            }
        }
    }

    fun openGallery() {
        photoPickerLauncher.launch(
            PickVisualMediaRequest(ActivityResultContracts.PickVisualMedia.ImageOnly)
        )
    }

    // Notification permission launcher for Android 13+ background service
    val notifPermissionLauncher = rememberLauncherForActivityResult(
        ActivityResultContracts.RequestPermission()
    ) { _ ->
        vm.setBackgroundService(true)
    }

    fun toggleBackgroundService(enable: Boolean) {
        if (!enable) {
            vm.setBackgroundService(false)
            return
        }
        val micOk = ContextCompat.checkSelfPermission(
            context, Manifest.permission.RECORD_AUDIO
        ) == PackageManager.PERMISSION_GRANTED
        if (!micOk) {
            vm.onMicPermissionDenied()
            return
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            val notifOk = ContextCompat.checkSelfPermission(
                context, Manifest.permission.POST_NOTIFICATIONS
            ) == PackageManager.PERMISSION_GRANTED
            if (!notifOk) {
                notifPermissionLauncher.launch(Manifest.permission.POST_NOTIFICATIONS)
                return
            }
        }
        vm.setBackgroundService(true)
    }

    val layoutDirection = if (state.currentLang.isRtl) LayoutDirection.Rtl else LayoutDirection.Ltr

    when (route) {
        AppRoute.Splash -> {
            SplashScreen(
                prefsLoaded = state.prefsLoaded,
                onFinished = {
                    route = if (state.prefs.onboarded) AppRoute.Home else AppRoute.Permissions
                }
            )
        }
        AppRoute.Permissions -> {
            PermissionsOnboardingScreen(onAccept = { route = AppRoute.Privacy })
        }
        AppRoute.Privacy -> {
            PrivacyOnboardingScreen(onAccept = { route = AppRoute.Identity })
        }
        AppRoute.Identity -> {
            IdentitySetupScreen(
                onSave = { user, assistant ->
                    vm.saveIdentity(user, assistant)
                    route = AppRoute.Home
                }
            )
        }
        AppRoute.Settings -> {
            CompositionLocalProvider(LocalLayoutDirection provides layoutDirection) {
                SettingsScreen(
                    state = state,
                    onBack = { route = AppRoute.Home },
                    onSelectLanguage = { vm.setLanguage(it) },
                    onSaveGeminiKey = { vm.saveGeminiKey(it) },
                    onSaveVoice = { name, pitch, rate, test -> vm.saveVoice(name, pitch, rate, test) },
                    onTestVoice = { vm.testVoice() },
                    onToggleOnlineVoice = { vm.setOnlineVoice(it) },
                    onToggleBackgroundService = { toggleBackgroundService(it) }
                )
            }
        }
        AppRoute.Home -> {
            LaunchedEffect(Unit) {
                vm.greetOnDashboardEntry()
            }
            CompositionLocalProvider(LocalLayoutDirection provides layoutDirection) {
                HomeDashboardShell(
                    state = state,
                    onSelectTab = { vm.setTab(it) },
                    onOpenSettings = { route = AppRoute.Settings },
                    onMicClick = { requestMicAndListen() },
                    onMusicClick = { vm.openExternalUrl("https://music.youtube.com") },
                    onStudyClick = { vm.handleUserText("آیت سناؤ") },
                    onJournalClick = { vm.setTab(2) },
                    onCitySave = { vm.setWeatherCity(it) },
                    onQuickCommand = { vm.handleUserText(it) },
                    onCameraClick = { requestCameraAndCapture() },
                    onGalleryClick = { openGallery() },
                    onAddNote = { vm.addNote(it) },
                    onDeleteNote = { vm.deleteNote(it) },
                    onAddReminder = { vm.addReminder(it) },
                    onDeleteReminder = { vm.deleteReminder(it) },
                    onSendChat = { vm.handleUserText(it) }
                )
            }
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class)
@Composable
private fun HomeDashboardShell(
    state: MainUiState,
    onSelectTab: (Int) -> Unit,
    onOpenSettings: () -> Unit,
    onMicClick: () -> Unit,
    onMusicClick: () -> Unit,
    onStudyClick: () -> Unit,
    onJournalClick: () -> Unit,
    onCitySave: (String) -> Unit,
    onQuickCommand: (String) -> Unit,
    onCameraClick: () -> Unit,
    onGalleryClick: () -> Unit,
    onAddNote: (String) -> Unit,
    onDeleteNote: (Int) -> Unit,
    onAddReminder: (String) -> Unit,
    onDeleteReminder: (Int) -> Unit,
    onSendChat: (String) -> Unit
) {
    val lang = state.currentLang
    val drawerState = rememberDrawerState(DrawerValue.Closed)
    val scope = rememberCoroutineScope()

    if (state.selectedTab != 0) {
        BackHandler { onSelectTab(0) }
    }

    ModalNavigationDrawer(
        drawerState = drawerState,
        drawerContent = {
            ModalDrawerSheet(drawerContainerColor = DostBg) {
                Spacer(modifier = Modifier.height(32.dp))
                Column(modifier = Modifier.padding(horizontal = 20.dp)) {
                    Text(
                        text = state.prefs.assistantName,
                        fontSize = 30.sp,
                        fontWeight = FontWeight.Bold,
                        color = DostTextPrimary
                    )
                    Text(
                        text = "${state.prefs.userName} · v3.4.0",
                        color = DostTextMuted,
                        fontSize = 14.sp
                    )
                }
                Spacer(modifier = Modifier.height(20.dp))
                DrawerItem(Icons.Filled.Home, lang.t("home")) {
                    scope.launch { drawerState.close() }
                    onSelectTab(0)
                }
                DrawerItem(Icons.Filled.CenterFocusStrong, lang.t("scan")) {
                    scope.launch { drawerState.close() }
                    onSelectTab(1)
                }
                DrawerItem(Icons.Filled.Psychology, lang.t("memories")) {
                    scope.launch { drawerState.close() }
                    onSelectTab(2)
                }
                DrawerItem(Icons.Filled.ChatBubbleOutline, lang.t("chat")) {
                    scope.launch { drawerState.close() }
                    onSelectTab(3)
                }
                DrawerItem(Icons.Filled.Language, "${lang.t("language")}: ${lang.native}") {
                    scope.launch { drawerState.close() }
                    onOpenSettings()
                }
                DrawerItem(Icons.Filled.Settings, lang.t("settings")) {
                    scope.launch { drawerState.close() }
                    onOpenSettings()
                }
            }
        }
    ) {
        Box(modifier = Modifier.fillMaxSize()) {
            Scaffold(
                containerColor = DostBg,
                contentWindowInsets = WindowInsets(0, 0, 0, 0),
                topBar = {
                    TopAppBar(
                        title = {
                            Text(
                                text = state.prefs.assistantName,
                                fontWeight = FontWeight.Bold,
                                color = Color.White
                            )
                        },
                        navigationIcon = {
                            IconButton(
                                onClick = { scope.launch { drawerState.open() } },
                                modifier = Modifier.testTag("drawer_menu_button")
                            ) {
                                Icon(
                                    Icons.Filled.Menu,
                                    contentDescription = stringResource(R.string.cd_drawer_menu),
                                    tint = Color.White
                                )
                            }
                        },
                        actions = {
                            IconButton(
                                onClick = onOpenSettings,
                                modifier = Modifier.testTag("topbar_language_button")
                            ) {
                                Icon(
                                    Icons.Filled.Language,
                                    contentDescription = stringResource(R.string.cd_language_button),
                                    tint = Color.White
                                )
                            }
                            IconButton(
                                onClick = onOpenSettings,
                                modifier = Modifier.testTag("topbar_settings_button")
                            ) {
                                Icon(
                                    Icons.Filled.Settings,
                                    contentDescription = stringResource(R.string.cd_settings_button),
                                    tint = Color.White
                                )
                            }
                        },
                        colors = TopAppBarDefaults.topAppBarColors(containerColor = DostBg)
                    )
                }
            ) { innerPadding ->
                Box(
                    modifier = Modifier
                        .fillMaxSize()
                        .padding(innerPadding)
                        .background(Brush.verticalGradient(listOf(DostTopGradient, DostBg)))
                ) {
                    when (state.selectedTab) {
                        0 -> HomeTab(
                            state = state,
                            onMicClick = onMicClick,
                            onMusicClick = onMusicClick,
                            onStudyClick = onStudyClick,
                            onJournalClick = onJournalClick,
                            onCitySave = onCitySave,
                            onOpenSettings = onOpenSettings,
                            onQuickCommand = onQuickCommand,
                            onCameraClick = onCameraClick,
                            onGalleryClick = onGalleryClick
                        )
                        1 -> ScanTab(
                            state = state,
                            onCameraClick = onCameraClick,
                            onGalleryClick = onGalleryClick
                        )
                        2 -> NotesTab(
                            notes = state.prefs.notes,
                            reminders = state.prefs.reminders,
                            onAddNote = onAddNote,
                            onDeleteNote = onDeleteNote,
                            onAddReminder = onAddReminder,
                            onDeleteReminder = onDeleteReminder
                        )
                        else -> ChatTab(state = state, onSend = onSendChat)
                    }
                }
            }

            // Custom bottom navigation bar with center floating mic FAB + navigationBarsPadding()
            Box(
                modifier = Modifier
                    .align(Alignment.BottomCenter)
                    .fillMaxWidth()
            ) {
                Column(
                    modifier = Modifier
                        .align(Alignment.BottomCenter)
                        .fillMaxWidth()
                        .background(DostBottomBar.copy(alpha = 0.96f))
                        .navigationBarsPadding()
                ) {
                    Box(
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(1.dp)
                            .background(DostBlue.copy(alpha = 0.22f))
                    )
                    Row(
                        modifier = Modifier
                            .fillMaxWidth()
                            .height(68.dp)
                            .padding(horizontal = 6.dp),
                        horizontalArrangement = Arrangement.SpaceAround,
                        verticalAlignment = Alignment.CenterVertically
                    ) {
                        BottomNavItem(Icons.Filled.Home, lang.t("home"), state.selectedTab == 0) {
                            onSelectTab(0)
                        }
                        BottomNavItem(Icons.Filled.CenterFocusStrong, lang.t("scan"), state.selectedTab == 1) {
                            onSelectTab(1)
                        }
                        Spacer(modifier = Modifier.width(64.dp))
                        BottomNavItem(Icons.Filled.Psychology, lang.t("memories"), state.selectedTab == 2) {
                            onSelectTab(2)
                        }
                        BottomNavItem(Icons.Filled.ChatBubbleOutline, lang.t("chat"), state.selectedTab == 3) {
                            onSelectTab(3)
                        }
                    }
                }

                FloatingActionButton(
                    onClick = onMicClick,
                    shape = CircleShape,
                    containerColor = if (state.listening) DostListeningRed else DostBlue,
                    contentColor = Color.White,
                    modifier = Modifier
                        .align(Alignment.TopCenter)
                        .navigationBarsPadding()
                        .padding(bottom = 38.dp)
                        .size(64.dp)
                        .testTag("bottom_mic_fab")
                ) {
                    Icon(
                        imageVector = if (state.listening) Icons.Filled.Stop else Icons.Filled.Mic,
                        contentDescription = stringResource(R.string.cd_mic_orb),
                        modifier = Modifier.size(30.dp)
                    )
                }
            }
        }
    }
}

@Composable
private fun DrawerItem(icon: ImageVector, label: String, onClick: () -> Unit) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(horizontal = 12.dp, vertical = 4.dp)
            .clip(RoundedCornerShape(28.dp))
            .background(DostCard)
            .clickable(onClick = onClick)
            .heightIn(min = 52.dp)
            .padding(horizontal = 16.dp, vertical = 12.dp),
        verticalAlignment = Alignment.CenterVertically
    ) {
        Icon(icon, contentDescription = null, tint = DostBlue)
        Spacer(modifier = Modifier.width(14.dp))
        Text(label, fontSize = 16.sp, color = DostTextPrimary)
    }
}

@Composable
private fun BottomNavItem(
    icon: ImageVector,
    label: String,
    selected: Boolean,
    onClick: () -> Unit
) {
    val tint = if (selected) DostBlue else DostTextMuted
    Column(
        modifier = Modifier
            .clip(RoundedCornerShape(14.dp))
            .clickable(onClick = onClick)
            .heightIn(min = 48.dp)
            .padding(horizontal = 10.dp, vertical = 4.dp),
        horizontalAlignment = Alignment.CenterHorizontally,
        verticalArrangement = Arrangement.Center
    ) {
        Box(
            modifier = Modifier
                .clip(RoundedCornerShape(99.dp))
                .background(if (selected) DostBlue.copy(alpha = 0.16f) else Color.Transparent)
                .padding(horizontal = 12.dp, vertical = 3.dp),
            contentAlignment = Alignment.Center
        ) {
            Icon(icon, contentDescription = label, tint = tint, modifier = Modifier.size(21.dp))
        }
        Spacer(modifier = Modifier.height(2.dp))
        Text(
            text = label,
            fontSize = 11.sp,
            fontWeight = if (selected) FontWeight.SemiBold else FontWeight.Normal,
            color = tint,
            maxLines = 1
        )
    }
}

private suspend fun compressImageUri(
    context: android.content.Context,
    uri: Uri
): Pair<ByteArray, String>? = withContext(Dispatchers.IO) {
    runCatching {
        val raw = context.contentResolver.openInputStream(uri)?.use { it.readBytes() } ?: return@withContext null
        val bitmap = BitmapFactory.decodeByteArray(raw, 0, raw.size) ?: return@withContext raw to "image/jpeg"
        val maxDim = 1024
        val scaled = if (bitmap.width > maxDim || bitmap.height > maxDim) {
            val ratio = maxDim.toFloat() / maxOf(bitmap.width, bitmap.height)
            Bitmap.createScaledBitmap(
                bitmap,
                (bitmap.width * ratio).toInt().coerceAtLeast(1),
                (bitmap.height * ratio).toInt().coerceAtLeast(1),
                true
            )
        } else {
            bitmap
        }
        val out = ByteArrayOutputStream()
        scaled.compress(Bitmap.CompressFormat.JPEG, 80, out)
        out.toByteArray() to "image/jpeg"
    }.getOrNull()
}
