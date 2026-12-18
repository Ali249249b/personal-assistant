import 'dart:typed_data';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:speech_to_text/speech_to_text.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:image_picker/image_picker.dart';

import 'tools.dart';

void main() => runApp(const PersonalAssistantApp());

const String serverUrl =
    'https://personal-assistant-server-3u4k.onrender.com';

class PersonalAssistantApp extends StatefulWidget {
  const PersonalAssistantApp({super.key});

  @override
  State<PersonalAssistantApp> createState() =>
      _PersonalAssistantAppState();
}

class _PersonalAssistantAppState extends State<PersonalAssistantApp> {
  bool urdu = true;
  int tab = 0;
  bool startListening = false; // ہوم کا مائیک دبانے پر

  @override
  void initState() {
    super.initState();
    loadLanguage();
  }

  Future<void> loadLanguage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool('urdu');
      if (saved != null && mounted) setState(() => urdu = saved);
    } catch (_) {}
  }

  Future<void> toggleLanguage() async {
    setState(() => urdu = !urdu);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('urdu', urdu);
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Personal Assistant',
      theme: appTheme(),
      builder: (context, child) => Directionality(
        textDirection: urdu ? TextDirection.rtl : TextDirection.ltr,
        child: child!,
      ),
      home: MainShell(
        urdu: urdu,
        tab: tab,
        onLanguage: toggleLanguage,
        onTab: (v) => setState(() => tab = v),
        startListening: startListening,
        onMic: () => setState(() {
          startListening = true;
          tab = 1;
        }),
        onListenStarted: () => startListening = false,
      ),
    );
  }
}

/// پوری ایپ کے رنگ ایک جگہ
class AppColors {
  static const Color bg = Color(0xFF17132B);
  static const Color surface = Color(0xFF251F45);
  static const Color navBar = Color(0xFF201A3D);
  static const Color outline = Color(0xFF4C4380);
  static const Color accent = Color(0xFFA78BFA);
  static const Color accentSoft = Color(0xFFC4B5FD);
  static const Color accentDeep = Color(0xFF5B45B0);
  static const Color userBubble = Color(0xFF3B3169);
  static const Color textMain = Color(0xFFF5F3FF);
  static const Color textMuted = Color(0xFFB7AFD9);
}

/// پوری ایپ کا ایک ہی انداز
ThemeData appTheme() {
  const background = AppColors.bg;
  const surface = AppColors.surface;
  const outline = AppColors.outline;
  const accent = AppColors.accent;
  final rounded =
      RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));

  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    // فونٹ build کے وقت شامل ہوتا ہے؛ نہ ملے تو فون کا اپنا فونٹ چلتا ہے
    fontFamily: 'NotoNaskh',
    scaffoldBackgroundColor: background,
    colorScheme: ColorScheme.fromSeed(
      seedColor: accent,
      brightness: Brightness.dark,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: background,
      surfaceTintColor: Colors.transparent,
      centerTitle: true,
    ),
    cardTheme: CardThemeData(
      color: surface,
      elevation: 0,
      margin: const EdgeInsets.symmetric(vertical: 5),
      shape: rounded,
    ),
    navigationBarTheme: const NavigationBarThemeData(
      backgroundColor: AppColors.navBar,
      indicatorColor: outline,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: surface,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: outline),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 50),
        shape: rounded,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
    ),
  );
}

class MainShell extends StatelessWidget {
  final bool urdu;
  final int tab;
  final VoidCallback onLanguage;
  final ValueChanged<int> onTab;
  final bool startListening;
  final VoidCallback onMic;
  final VoidCallback onListenStarted;

  const MainShell({
    super.key,
    required this.urdu,
    required this.tab,
    required this.onLanguage,
    required this.onTab,
    required this.startListening,
    required this.onMic,
    required this.onListenStarted,
  });

  String t(String en, String ur) => urdu ? ur : en;

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(
        urdu: urdu,
        onMic: onMic,
        onType: () => onTab(1),
        onAllTools: () => onTab(2),
      ),
      ChatPage(
        urdu: urdu,
        active: tab == 1,
        startListening: startListening,
        onListenStarted: onListenStarted,
      ),
      ToolsPage(
        urdu: urdu,
        onImageStudio: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (_) => ImageStudioPage(urdu: urdu),
            ),
          );
        },
      ),
      SettingsPage(urdu: urdu, onLanguage: onLanguage),
    ];

    return Scaffold(
      appBar: tab == 0 ? null : AppBar(
        title: Text(
          t('Personal Assistant', 'ذاتی معاون'),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: onLanguage,
            icon: const Icon(Icons.language),
          ),
        ],
      ),
      body: SafeArea(
        child: IndexedStack(
          index: tab,
          children: [
            for (var i = 0; i < pages.length; i++)
              TickerMode(enabled: tab == i, child: pages[i]),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: onTab,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home),
            label: t('Home', 'ہوم'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.chat_bubble_outline),
            selectedIcon: const Icon(Icons.chat),
            label: t('Chat', 'چیٹ'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.grid_view),
            label: t('Tools', 'ٹولز'),
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            label: t('Settings', 'سیٹنگز'),
          ),
        ],
      ),
    );
  }
}

// ================= HOME PAGE =================

class HomePage extends StatelessWidget {
  final bool urdu;
  final VoidCallback onMic;
  final VoidCallback onType;
  final VoidCallback onAllTools;

  const HomePage({
    super.key,
    required this.urdu,
    required this.onMic,
    required this.onType,
    required this.onAllTools,
  });

  String t(String en, String ur) => urdu ? ur : en;

  void open(BuildContext context, Widget page) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }

  Widget toolButton(IconData icon, String label, VoidCallback onPressed) {
    return Expanded(
      child: Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
            child: Column(
              children: [
                Icon(icon, size: 30, color: AppColors.accentSoft),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 15),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 32, 20, 20),
      children: [
        Text(
          t('Speak, I am listening', 'بولیے، میں سن رہا ہوں'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 28, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),
        Text(
          t('Tap the mic and say it', 'مائیک دبائیں اور اپنی بات کہیں'),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, color: AppColors.textMuted),
        ),
        const SizedBox(height: 22),
        Center(
          child: MicWithWaves(
            label: t('Start speaking', 'بولنا شروع کریں'),
            onTap: onMic,
          ),
        ),
        const SizedBox(height: 22),
        Center(
          child: OutlinedButton(
            onPressed: onType,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.textMain,
              side: const BorderSide(color: AppColors.outline),
              minimumSize: const Size(140, 48),
            ),
            child: Text(
              t('Type instead', 'لکھ کر پوچھیں'),
              style: const TextStyle(fontSize: 16),
            ),
          ),
        ),
        const SizedBox(height: 44),
        Row(
          children: [
            toolButton(
              Icons.image_outlined,
              t('Image Studio', 'امیج اسٹوڈیو'),
              () => open(context, ImageStudioPage(urdu: urdu)),
            ),
            const SizedBox(width: 10),
            toolButton(
              Icons.translate,
              t('Translator', 'مترجم'),
              () => open(context, TextToolPage(urdu: urdu, tool: textTools[0])),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            toolButton(
              Icons.event_note,
              t('Daily Plan', 'روزمرہ منصوبہ'),
              () => open(context, TextToolPage(urdu: urdu, tool: textTools[3])),
            ),
            const SizedBox(width: 10),
            toolButton(Icons.grid_view, t('All Tools', 'تمام ٹولز'), onAllTools),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            toolButton(
              Icons.newspaper,
              t('Today\'s News', 'آج کی خبریں'),
              () => open(context, NewsPage(urdu: urdu)),
            ),
          ],
        ),
      ],
    );
  }
}

// ================= MIC WITH ROTATING WAVES =================

class MicWithWaves extends StatefulWidget {
  final String label;
  final VoidCallback onTap;

  const MicWithWaves({super.key, required this.label, required this.onTap});

  @override
  State<MicWithWaves> createState() => _MicWithWavesState();
}

class _MicWithWavesState extends State<MicWithWaves>
    with SingleTickerProviderStateMixin {
  late final AnimationController spin = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 8),
  )..repeat();

  @override
  void dispose() {
    spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 240,
      height: 240,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: CustomPaint(painter: WavePainter(spin)),
            ),
          ),
          Semantics(
            button: true,
            label: widget.label,
            child: Material(
              color: AppColors.accent,
              shape: const CircleBorder(),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: widget.onTap,
                child: const SizedBox(
                  width: 150,
                  height: 150,
                  child: Icon(Icons.mic_none, size: 68, color: AppColors.bg),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class WavePainter extends CustomPainter {
  final Animation<double> spin;

  WavePainter(this.spin) : super(repaint: spin);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final turn = spin.value * 2 * math.pi;

    // تین لہریں: [رداس، اونچائی، موڑ، رفتار]
    const waves = [
      [88.0, 5.0, 6.0, 1.0],
      [99.0, 6.0, 5.0, -1.0],
      [109.0, 5.0, 7.0, 2.0],
    ];
    const colors = [Color(0xCCC4B5FD), Color(0x99A78BFA), Color(0x664FC3F7)];

    for (var w = 0; w < waves.length; w++) {
      final radius = waves[w][0];
      final height = waves[w][1];
      final bumps = waves[w][2];
      final shift = turn * waves[w][3];
      final path = Path();

      for (var i = 0; i <= 120; i++) {
        final angle = i / 120 * 2 * math.pi;
        final r = radius + height * math.sin(bumps * (angle + shift));
        final point = center + Offset(math.cos(angle), math.sin(angle)) * r;
        if (i == 0) {
          path.moveTo(point.dx, point.dy);
        } else {
          path.lineTo(point.dx, point.dy);
        }
      }

      canvas.drawPath(
        path..close(),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = colors[w],
      );
    }
  }

  @override
  bool shouldRepaint(WavePainter oldDelegate) => false;
}

// ================= IMAGE STUDIO =================

class ImageStudioPage extends StatefulWidget {
  final bool urdu;

  const ImageStudioPage({super.key, required this.urdu});

  @override
  State<ImageStudioPage> createState() => _ImageStudioPageState();
}

class _ImageStudioPageState extends State<ImageStudioPage> {
  final ImagePicker picker = ImagePicker();
  final TextEditingController promptController = TextEditingController();

  XFile? selectedImage;
  Uint8List? generatedImage;

  bool analyzing = false;
  bool generating = false;
  bool serverImageOk = true; // سرور ناکام ہو تو مفت سروس
  bool usedFree = false;

  String get chooseText =>
      widget.urdu ? 'گیلری سے تصویر منتخب کریں' : 'Choose from Gallery';

  String get promptHint =>
      widget.urdu ? 'تصویر کے بارے میں سوال لکھیں...' : 'Ask about this image...';

  @override
  void dispose() {
    promptController.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // گیلری سے تصویر منتخب کریں
  Future<void> pickImage() async {
    try {
      final image = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1600,
      );

      if (image == null) return;

      setState(() {
        selectedImage = image;
        generatedImage = null;
      });
    } catch (e) {
      showMessage(
        widget.urdu
            ? 'تصویر منتخب نہیں ہو سکی۔'
            : 'Could not select image.',
      );
    }
  }

  // منتخب تصویر AI کو بھیجیں
  Future<void> analyzeImage() async {
    if (selectedImage == null || analyzing) return;

    final question = promptController.text.trim().isEmpty
        ? (widget.urdu
            ? 'اس تصویر کو دیکھ کر مجھے تفصیل بتائیں۔'
            : 'Please describe this image.')
        : promptController.text.trim();

    setState(() => analyzing = true);

    try {
      final bytes = await selectedImage!.readAsBytes();
      final imageBase64 = base64Encode(bytes);

      final extension = selectedImage!.name.toLowerCase();
      final mimeType = extension.endsWith('.png')
          ? 'image/png'
          : extension.endsWith('.webp')
              ? 'image/webp'
              : 'image/jpeg';

      final response = await http
          .post(
            Uri.parse('$serverUrl/api/chat'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'message': question,
              'imageBase64': imageBase64,
              'mimeType': mimeType,
            }),
          )
          .timeout(const Duration(seconds: 120));

      final data = jsonDecode(utf8.decode(response.bodyBytes));

      if (response.statusCode == 200) {
        if (!mounted) return;

        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: Text(widget.urdu ? 'AI کا جواب' : 'AI Answer'),
            content: SingleChildScrollView(
              child: Text(
                (data['reply'] ?? 'No response').toString(),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(widget.urdu ? 'بند کریں' : 'Close'),
              ),
            ],
          ),
        );
      } else {
        showMessage(
          (data['error'] ?? 'Server error').toString(),
        );
      }
    } catch (e) {
      showMessage(
        widget.urdu
            ? 'کنکشن کی خرابی، دوبارہ کوشش کریں۔'
            : 'Connection error, please try again.',
      );
    } finally {
      if (mounted) setState(() => analyzing = false);
    }
  }

  // نئی AI تصویر بنائیں
  Future<void> generateImage() async {
    final prompt = promptController.text.trim();

    if (prompt.isEmpty) {
      showMessage(
        widget.urdu
            ? 'پہلے تصویر کی تفصیل لکھیں۔'
            : 'Please enter an image description first.',
      );
      return;
    }

    if (generating) return;

    setState(() {
      generating = true;
      generatedImage = null;
      usedFree = false;
    });

    Uint8List? result;
    var free = false;

    // 1) پہلے آپ کا سرور (Gemini)
    if (serverImageOk) {
      try {
        final response = await http
            .post(
              Uri.parse('$serverUrl/api/generate-image'),
              headers: {'Content-Type': 'application/json'},
              body: jsonEncode({'prompt': prompt}),
            )
            .timeout(const Duration(seconds: 180));

        final data = jsonDecode(utf8.decode(response.bodyBytes));

        if (response.statusCode == 200 && data['imageBase64'] != null) {
          result = base64Decode(data['imageBase64']);
        } else {
          serverImageOk = false;
        }
      } catch (_) {
        serverImageOk = false;
      }
    }

    // 2) سرور ناکام ہو تو مفت سروس
    if (result == null) {
      try {
        result = await freeImage(prompt);
        free = result != null;
      } catch (_) {}
    }

    if (!mounted) return;

    setState(() {
      generating = false;
      generatedImage = result;
      usedFree = free;
    });

    if (result == null) {
      showMessage(
        widget.urdu
            ? 'تصویر نہیں بن سکی، کچھ دیر بعد کوشش کریں۔'
            : 'Image generation failed, please try later.',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.urdu ? 'امیج اسٹوڈیو' : 'Image Studio'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Icon(
            Icons.auto_awesome,
            size: 55,
            color: AppColors.accentSoft,
          ),
          const SizedBox(height: 12),
          Text(
            widget.urdu
                ? 'AI کے ساتھ تصاویر دیکھیں اور بنائیں'
                : 'Analyze and create images with AI',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 22),

          // منتخب تصویر
          Container(
            height: 230,
            width: double.infinity,
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.outline),
            ),
            child: selectedImage == null
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(
                          Icons.add_photo_alternate_outlined,
                          size: 65,
                          color: Colors.white54,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          widget.urdu
                              ? 'ابھی کوئی تصویر منتخب نہیں'
                              : 'No image selected',
                          style: const TextStyle(color: Colors.white60),
                        ),
                      ],
                    ),
                  )
                : ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: FutureBuilder<Uint8List>(
                      future: selectedImage!.readAsBytes(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const Center(
                            child: CircularProgressIndicator(),
                          );
                        }
                        return Image.memory(
                          snapshot.data!,
                          fit: BoxFit.contain,
                        );
                      },
                    ),
                  ),
          ),
          const SizedBox(height: 14),

          // گیلری بٹن
          FilledButton.icon(
            onPressed: analyzing || generating ? null : pickImage,
            icon: const Icon(Icons.photo_library),
            label: Text(chooseText),
          ),
          const SizedBox(height: 18),

          TextField(
            controller: promptController,
            minLines: 2,
            maxLines: 4,
            decoration: InputDecoration(
              hintText: promptHint,
              filled: true,
              fillColor: AppColors.surface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
          ),
          const SizedBox(height: 12),

          // تصویر کے بارے میں سوال
          FilledButton.icon(
            onPressed: selectedImage == null || analyzing || generating
                ? null
                : analyzeImage,
            icon: analyzing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.visibility),
            label: Text(
              analyzing
                  ? (widget.urdu ? 'AI دیکھ رہا ہے...' : 'AI is analyzing...')
                  : (widget.urdu ? 'AI سے تصویر کا تجزیہ کروائیں' : 'Ask AI about image'),
            ),
          ),
          const SizedBox(height: 10),

          // نئی تصویر بنائیں
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.accentDeep,
            ),
            onPressed: generating || analyzing ? null : generateImage,
            icon: generating
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.auto_awesome),
            label: Text(
              generating
                  ? (widget.urdu ? 'تصویر بن رہی ہے...' : 'Creating image...')
                  : (widget.urdu ? 'نئی AI تصویر بنائیں' : 'Generate AI Image'),
            ),
          ),

          if (generatedImage != null) ...[
            const SizedBox(height: 25),
            Text(
              (widget.urdu ? 'آپ کی بنائی گئی تصویر' : 'Your Generated Image') +
                  (usedFree ? (widget.urdu ? ' (مفت سروس)' : ' (free service)') : ''),
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.memory(
                generatedImage!,
                fit: BoxFit.contain,
              ),
            ),
          ],
          const SizedBox(height: 25),
        ],
      ),
    );
  }
}

// ================= CHAT PAGE =================

class ChatPage extends StatefulWidget {
  final bool urdu;
  final bool startListening;
  final VoidCallback onListenStarted;
  final bool active;

  const ChatPage({
    super.key,
    required this.urdu,
    required this.active,
    required this.startListening,
    required this.onListenStarted,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final TextEditingController controller = TextEditingController();
  final ScrollController scroll = ScrollController();
  final List<Map<String, dynamic>> messages = [];

  final SpeechToText speech = SpeechToText();
  final FlutterTts tts = FlutterTts();

  static const String storageKey = 'personal_assistant_chat';
  static const String voiceKey = 'voice_gender';

  String voiceGender = 'female'; // 'female' یا 'male'

  bool loading = false;
  bool listening = false;
  bool speechReady = false;
  bool restoring = true;
  int? speakingIndex;
  bool askedByVoice = false; // آواز سے پوچھا تو جواب بھی آواز میں
  bool ttsWarned = false;
  bool ignoreSpeech = false; // بھیجنے کے بعد مائیک کے باقی نتیجے نظر انداز کریں

  @override
  void initState() {
    super.initState();
    loadMessages();

    tts.setCompletionHandler(() {
      if (mounted) setState(() => speakingIndex = null);
    });
    tts.setErrorHandler((_) {
      if (mounted) setState(() => speakingIndex = null);
    });
  }

  @override
  void didUpdateWidget(ChatPage oldWidget) {
    super.didUpdateWidget(oldWidget);

    // چیٹ سے باہر جائیں تو مائیک بند کر دیں
    if (oldWidget.active && !widget.active && listening) {
      ignoreSpeech = true;
      listening = false;
      speech.cancel();
    }

    // ہوم کا مائیک دبایا گیا
    if (widget.startListening && !oldWidget.startListening && !restoring) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        widget.onListenStarted();
        if (!listening && !loading) toggleListening();
      });
    }
  }

  Future<void> loadMessages() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(storageKey);
      voiceGender = prefs.getString(voiceKey) == 'male' ? 'male' : 'female';

      if (saved != null) {
        final decoded = jsonDecode(saved);
        if (decoded is List) {
          messages.addAll(
            decoded.whereType<Map>().map(
              (m) => Map<String, dynamic>.from(m),
            ).where((m) => m['pending'] != true),
          );
        }
      }
    } catch (_) {}

    if (!mounted) return;
    setState(() => restoring = false);
    scrollToBottom();

    if (widget.startListening) {
      widget.onListenStarted();
      toggleListening();
    }
  }

  Future<void> saveMessages() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        storageKey,
        jsonEncode(messages.where((m) => m['pending'] != true).toList()),
      );
    } catch (_) {}
  }

  void showMsg(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(text)),
    );
  }

  void scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (scroll.hasClients) {
        scroll.animateTo(
          scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> newChat() async {
    if (loading) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(widget.urdu ? 'نئی گفتگو' : 'New Chat'),
        content: Text(
          widget.urdu
              ? 'کیا آپ پرانی گفتگو ختم کرنا چاہتے ہیں؟'
              : 'Clear the current conversation?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(widget.urdu ? 'نہیں' : 'Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(widget.urdu ? 'جی ہاں' : 'Yes'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await tts.stop();
    await speech.cancel();

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(storageKey);

    if (!mounted) return;

    setState(() {
      messages.clear();
      listening = false;
      speakingIndex = null;
    });
  }

  Future<void> toggleListening() async {
    if (listening) {
      await speech.stop();
      if (mounted) setState(() => listening = false);
      return;
    }

    await tts.stop();

    if (!speechReady) {
      speechReady = await speech.initialize();
    }
    if (!mounted) return;

    // ہر بار موجودہ سکرین کے سننے والے لگائیں
    speech.statusListener = (status) {
      if ((status == 'done' || status == 'notListening') && mounted) {
        setState(() => listening = false);
      }
    };
    speech.errorListener = (_) {
      if (mounted) setState(() => listening = false);
    };

    if (!speechReady) {
      showMsg(
        widget.urdu
            ? 'مائیکروفون کی اجازت نہیں ملی۔'
            : 'Microphone permission denied.',
      );
      return;
    }

    String? localeId;
    try {
      final locales = await speech.locales();
      for (final l in locales) {
        if (l.localeId.toLowerCase().startsWith(
              widget.urdu ? 'ur' : 'en',
            )) {
          localeId = l.localeId;
          break;
        }
      }
    } catch (_) {}

    if (!mounted) return;
    ignoreSpeech = false;
    setState(() => listening = true);

    await speech.listen(
      onResult: (result) {
        if (!mounted || ignoreSpeech) return;
        setState(() {
          controller.text = result.recognizedWords;
          controller.selection = TextSelection.fromPosition(
            TextPosition(offset: controller.text.length),
          );
        });

        // بولنا ختم ہو جائے تو خود بخود بھیج دیں
        if (result.finalResult &&
            controller.text.trim().isNotEmpty &&
            !loading) {
          askedByVoice = true;
          send();
        }
      },
      localeId: localeId,
      listenFor: const Duration(seconds: 30),
      pauseFor: const Duration(seconds: 4),
    );
  }

  // آواز میں پڑھنے سے پہلے علامتیں اور لنکس ہٹا دیں
  String cleanForSpeech(String s) {
    return s
        .replaceAll(RegExp(r'https?://\S+'), '')
        .replaceAll(RegExp(r'[*#_`>~|]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  // مرد / عورت کی آواز کا انتخاب محفوظ کریں
  Future<void> setVoiceGender(String gender) async {
    if (gender == voiceGender) return;
    setState(() => voiceGender = gender);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(voiceKey, gender);
    } catch (_) {}
    showMsg(
      widget.urdu
          ? (gender == 'male' ? 'مردانہ آواز منتخب ہو گئی۔' : 'زنانہ آواز منتخب ہو گئی۔')
          : (gender == 'male' ? 'Male voice selected.' : 'Female voice selected.'),
    );
  }

  // فون کی آوازوں میں سے مرد/عورت کی آواز چنیں۔
  // اگر نام سے پہچان نہ ہو سکے تو صرف پچ (آواز کی باریکی) بدلتی ہے،
  // جو ہر فون پر کام کرتی ہے۔
  Future<void> applyVoice(String lang) async {
    final male = voiceGender == 'male';

    try {
      final voices = await tts.getVoices;
      if (voices is List) {
        final key = lang.toLowerCase().replaceAll('_', '-');
        final sameLang = <Map<String, String>>[];

        for (final v in voices) {
          if (v is! Map) continue;
          final m = v.map((k, val) => MapEntry(k.toString(), val.toString()));
          final loc = (m['locale'] ?? '').toLowerCase().replaceAll('_', '-');
          if (loc == key) sameLang.add(m);
        }

        bool hasWord(Map<String, String> m, String word) =>
            (m['name'] ?? '').toLowerCase().contains(word);

        Map<String, String>? pick;
        for (final m in sameLang) {
          final isFemale = hasWord(m, 'female');
          final isMale = hasWord(m, 'male') && !isFemale;
          if (male ? isMale : isFemale) {
            pick = m;
            break;
          }
        }

        if (pick != null) {
          await tts.setVoice({
            'name': pick['name']!,
            'locale': pick['locale']!,
          });
        }
      }
    } catch (_) {}

    // مرد کی آواز بھاری، عورت کی ہلکی
    await tts.setPitch(male ? 0.7 : 1.15);
  }

  Future<void> copyMessage(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(widget.urdu ? 'کاپی ہو گیا' : 'Copied')),
    );
  }

  Future<void> toggleSpeak(int index) async {
    if (speakingIndex == index) {
      await tts.stop();
      if (mounted) setState(() => speakingIndex = null);
      return;
    }

    await tts.stop();

    final lang = widget.urdu ? 'ur-PK' : 'en-US';

    try {
      final available = await tts.isLanguageAvailable(lang);
      if (available != true && !ttsWarned) {
        ttsWarned = true;
        showMsg(
          widget.urdu
              ? 'فون میں اردو آواز انسٹال نہیں۔ سیٹنگز > ٹیکسٹ ٹو اسپیچ > Google میں اردو وائس ڈاؤن لوڈ کریں۔'
              : 'Voice not installed. Install it in Settings > Text-to-speech.',
        );
      }
    } catch (_) {}

    await tts.setLanguage(lang);
    await tts.setSpeechRate(0.45);
    await applyVoice(lang);

    final text = cleanForSpeech(messages[index]['text'] as String);
    if (text.isEmpty) return;

    setState(() => speakingIndex = index);
    await tts.speak(text);
  }

  Future<void> send() async {
    final value = controller.text.trim();
    if (value.isEmpty || loading || restoring) return;

    // مائیک مکمل بند کریں تاکہ بھیجے گئے متن کا کوئی نتیجہ باکس میں واپس نہ آئے
    ignoreSpeech = true;
    try {
      await speech.cancel();
    } catch (_) {}
    listening = false;

    final byVoice = askedByVoice;
    askedByVoice = false;

    final past = messages.where((m) => m['pending'] != true).toList();
    final recent = past.length > 20
        ? past.sublist(past.length - 20)
        : past;

    // Backend کے لیے درست history format
    final historyPayload = recent.map((m) => {
      'role': m['user'] == true ? 'user' : 'assistant',
      'content': m['text'],
    }).toList();

    setState(() {
      loading = true;
      messages.add({'user': true, 'text': value});
      messages.add({
        'user': false,
        'pending': true,
        'text': widget.urdu ? 'جواب آ رہا ہے...' : 'Thinking...',
      });
      controller.clear();
    });

    scrollToBottom();
    await saveMessages();

    String reply;
    var ok = false;

    try {
      final response = await http.post(
        Uri.parse('$serverUrl/api/chat'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'message': value,
          'history': historyPayload,
        }),
      ).timeout(const Duration(seconds: 90));

      final data = jsonDecode(utf8.decode(response.bodyBytes));

      ok = response.statusCode == 200;
      reply = response.statusCode == 200
          ? (data['reply'] ?? 'No response').toString()
          : (data['error'] ?? 'Server error').toString();
    } catch (e) {
      reply = widget.urdu
          ? 'کنکشن کی خرابی، دوبارہ کوشش کریں۔'
          : 'Connection error, please try again.';
    }

    if (!mounted) return;

    setState(() {
      messages.removeWhere((m) => m['pending'] == true);
      messages.add({'user': false, 'text': reply});
      loading = false;
    });

    await saveMessages();
    scrollToBottom();

    // آواز سے سوال کیا تھا تو جواب بول کر سنائیں
    if (byVoice && ok && mounted && widget.active) {
      toggleSpeak(messages.length - 1);
    }
  }

  @override
  void dispose() {
    speech.cancel();
    tts.stop();
    controller.dispose();
    scroll.dispose();
    super.dispose();
  }

  Widget emptyChat() {
    final questions = widget.urdu
        ? [
            'مجھے آج کے لیے کوئی مفید مشورہ دیں',
            'ایک چھٹی کی درخواست لکھ دیں',
            'آسان اور جلدی بننے والا کھانا بتائیں',
          ]
        : [
            'Give me a useful tip for today',
            'Write a leave application',
            'Suggest a quick, easy meal',
          ];

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.auto_awesome, size: 48, color: AppColors.accentSoft),
            const SizedBox(height: 14),
            Text(
              widget.urdu ? 'میں کیا مدد کروں؟' : 'How can I help?',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 18),
            for (final q in questions)
              Card(
                child: ListTile(
                  title: Text(q, textAlign: TextAlign.center),
                  onTap: () {
                    controller.text = q;
                    send();
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  widget.urdu ? 'آپ کی گفتگو' : 'Your Conversation',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              PopupMenuButton<String>(
                tooltip: widget.urdu ? 'آواز' : 'Voice',
                icon: Icon(
                  voiceGender == 'male' ? Icons.man : Icons.woman,
                  color: AppColors.accentSoft,
                ),
                onSelected: setVoiceGender,
                itemBuilder: (context) => [
                  CheckedPopupMenuItem<String>(
                    value: 'female',
                    checked: voiceGender == 'female',
                    child: Text(widget.urdu ? 'زنانہ آواز' : 'Female voice'),
                  ),
                  CheckedPopupMenuItem<String>(
                    value: 'male',
                    checked: voiceGender == 'male',
                    child: Text(widget.urdu ? 'مردانہ آواز' : 'Male voice'),
                  ),
                ],
              ),
              IconButton(
                onPressed: loading || restoring ? null : newChat,
                icon: const Icon(
                  Icons.add_comment_outlined,
                  color: AppColors.accentSoft,
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: restoring
              ? const Center(child: CircularProgressIndicator())
              : messages.isEmpty
                  ? emptyChat()
                  : ListView.builder(
                      controller: scroll,
                      padding: const EdgeInsets.all(14),
                      itemCount: messages.length,
                      itemBuilder: (context, i) {
                        final isUser = messages[i]['user'] == true;
                        final pending = messages[i]['pending'] == true;

                        return Align(
                          alignment: isUser
                              ? AlignmentDirectional.centerEnd
                              : AlignmentDirectional.centerStart,
                          child: GestureDetector(
                           // پیغام دبا کر رکھیں تو کاپی ہو جائے
                           onLongPress: () =>
                               copyMessage(messages[i]['text'] as String),
                           child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 5),
                            padding: const EdgeInsets.all(12),
                            constraints: const BoxConstraints(maxWidth: 300),
                            decoration: BoxDecoration(
                              color: isUser
                                  ? AppColors.userBubble
                                  : AppColors.surface,
                              border: isUser
                                  ? null
                                  : Border.all(color: AppColors.outline),
                              borderRadius: BorderRadiusDirectional.only(
                                topStart: const Radius.circular(18),
                                topEnd: const Radius.circular(18),
                                bottomStart: Radius.circular(isUser ? 18 : 4),
                                bottomEnd: Radius.circular(isUser ? 4 : 18),
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (isUser)
                                  Text(messages[i]['text'] as String)
                                else
                                  FormattedReply(messages[i]['text'] as String),
                                if (!isUser && !pending)
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      IconButton(
                                        onPressed: () => copyMessage(
                                            messages[i]['text'] as String),
                                        icon: const Icon(
                                          Icons.copy,
                                          color: AppColors.accentSoft,
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () => toggleSpeak(i),
                                        icon: Icon(
                                          speakingIndex == i
                                              ? Icons.stop_circle_outlined
                                              : Icons.volume_up_outlined,
                                          color: AppColors.accentSoft,
                                        ),
                                      ),
                                    ],
                                  ),
                              ],
                            ),
                           ),
                          ),
                        );
                      },
                    ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    decoration: InputDecoration(
                      hintText: listening
                          ? (widget.urdu ? 'سن رہا ہوں...' : 'Listening...')
                          : (widget.urdu
                              ? 'اپنا سوال لکھیں...'
                              : 'Ask your question...'),
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (_) => send(),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filledTonal(
                  onPressed: loading || restoring ? null : toggleListening,
                  icon: Icon(listening ? Icons.stop : Icons.mic),
                ),
                const SizedBox(width: 6),
                IconButton.filled(
                  onPressed: loading || restoring ? null : send,
                  icon: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ================= TOOLS PAGE =================

class ToolsPage extends StatelessWidget {
  final bool urdu;
  final VoidCallback onImageStudio;

  const ToolsPage({
    super.key,
    required this.urdu,
    required this.onImageStudio,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          urdu ? 'تمام ٹولز' : 'All Tools',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Card(
          color: AppColors.surface,
          child: ListTile(
            leading: const Icon(
              Icons.image,
              color: AppColors.accentSoft,
            ),
            title: Text(urdu ? 'امیج اسٹوڈیو' : 'Image Studio'),
            subtitle: Text(
              urdu ? 'تصاویر منتخب کریں اور بنائیں' : 'Analyze and create images',
            ),
            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
            onTap: onImageStudio,
          ),
        ),
        ...extraToolCards(context, urdu),
      ],
    );
  }
}

// ================= SETTINGS PAGE =================

class SettingsPage extends StatelessWidget {
  final bool urdu;
  final VoidCallback onLanguage;

  const SettingsPage({
    super.key,
    required this.urdu,
    required this.onLanguage,
  });

  Widget sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.bold,
          color: AppColors.textMuted,
        ),
      ),
    );
  }

  Widget contactRow(IconData icon, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.accentSoft),
          const SizedBox(width: 12),
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: SelectableText(
                value,
                textDirection: TextDirection.ltr,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.accentDeep,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.auto_awesome,
                    size: 30,
                    color: AppColors.textMain,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        urdu ? 'ذاتی معاون' : 'Personal Assistant',
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        urdu
                            ? 'اردو اور انگریزی میں آپ کا AI ساتھی'
                            : 'Your AI companion in Urdu and English',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        sectionTitle(urdu ? 'عمومی' : 'GENERAL'),
        Card(
          child: ListTile(
            leading: const Icon(Icons.language, color: AppColors.accentSoft),
            title: Text(urdu ? 'زبان' : 'Language'),
            subtitle: Text(urdu ? 'اردو' : 'English'),
            trailing: const Icon(Icons.swap_horiz),
            onTap: onLanguage,
          ),
        ),
        sectionTitle(urdu ? 'ایپ کے بارے میں' : 'ABOUT'),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  urdu
                      ? '• چیٹ اور آواز سے سوال و جواب\n'
                          '• امیج اسٹوڈیو\n'
                          '• مترجم، خلاصہ اور تحریر میں مدد\n'
                          '• روزمرہ منصوبہ اور حوصلہ افزا بات\n'
                          '• آج کی خبریں اور ویکیپیڈیا سرچ'
                      : '• Chat and voice Q&A\n'
                          '• Image Studio\n'
                          '• Translator, summarizer and writing helper\n'
                          '• Daily plan and daily motivation\n'
                          '• Today\'s news and Wikipedia search',
                  style: const TextStyle(height: 1.7),
                ),
                const Divider(height: 30),
                Text(
                  urdu ? 'بنانے والے' : 'Developer',
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  urdu ? 'عبدالرحمٰن' : 'Abdul Rehman',
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                contactRow(Icons.email_outlined, 'Ali6066767@gmail.com'),
                contactRow(Icons.phone_outlined, '+92 300 6369224'),
                const SizedBox(height: 14),
                Text(
                  urdu ? 'ورژن 1.0.0' : 'Version 1.0.0',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// جواب کے ** اور ``` والے نشان ہٹا کر صاف شکل میں دکھائیں
class FormattedReply extends StatelessWidget {
  const FormattedReply(this.text, {super.key});

  final String text;

  List<InlineSpan> boldSpans(String s) {
    final pieces = s.split('**');
    // نشان جوڑوں میں نہ ہوں تو متن ویسا ہی رہنے دیں
    if (pieces.length.isEven) return [TextSpan(text: s)];
    return [
      for (var i = 0; i < pieces.length; i++)
        TextSpan(
          text: pieces[i],
          style: i.isOdd ? const TextStyle(fontWeight: FontWeight.bold) : null,
        ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final blocks = <Widget>[];
    final buffer = <String>[];
    var inCode = false;

    void flush() {
      final joined = buffer.join('\n');
      buffer.clear();
      if (joined.trim().isEmpty) return;

      if (inCode) {
        // کوڈ ہمیشہ بائیں سے دائیں
        blocks.add(
          Container(
            width: double.infinity,
            margin: const EdgeInsets.symmetric(vertical: 4),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.black38,
              borderRadius: BorderRadius.circular(8),
            ),
            child: SelectableText(
              joined,
              textDirection: TextDirection.ltr,
              style: const TextStyle(fontFamily: 'monospace'),
            ),
          ),
        );
      } else {
        blocks.add(Text.rich(TextSpan(children: boldSpans(joined))));
      }
    }

    for (final line in text.split('\n')) {
      if (line.trimLeft().startsWith('```')) {
        flush();
        inCode = !inCode;
        continue;
      }
      buffer.add(
        inCode
            ? line
            : line
                .replaceFirst(RegExp(r'^\s*#{1,6}\s+'), '')
                .replaceFirst(RegExp(r'^(\s*)[*-]\s+'), '• ')
                .replaceAll('`', ''),
      );
    }
    flush();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: blocks,
    );
  }
}
