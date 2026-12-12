import 'dart:typed_data';
import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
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

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Personal Assistant',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B1220),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF35BDF2),
          brightness: Brightness.dark,
        ),
      ),
      builder: (context, child) => Directionality(
        textDirection: urdu ? TextDirection.rtl : TextDirection.ltr,
        child: child!,
      ),
      home: MainShell(
        urdu: urdu,
        tab: tab,
        onLanguage: () => setState(() => urdu = !urdu),
        onTab: (v) => setState(() => tab = v),
      ),
    );
  }
}

class MainShell extends StatelessWidget {
  final bool urdu;
  final int tab;
  final VoidCallback onLanguage;
  final ValueChanged<int> onTab;

  const MainShell({
    super.key,
    required this.urdu,
    required this.tab,
    required this.onLanguage,
    required this.onTab,
  });

  String t(String en, String ur) => urdu ? ur : en;

  @override
  Widget build(BuildContext context) {
    final pages = [
      HomePage(
        urdu: urdu,
        onOpen: (i) {
          if (i == 4) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => WikiSearchPage(urdu: urdu),
              ),
            );
          } else if (i == 0 || i == 1) {
            onTab(1);
          } else if (i == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ImageStudioPage(urdu: urdu),
              ),
            );
          } else {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => FeaturePage(urdu: urdu, index: i),
              ),
            );
          }
        },
      ),
      ChatPage(urdu: urdu),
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
      appBar: AppBar(
        title: const Row(
          children: [
            Icon(Icons.auto_awesome, color: Color(0xFF54C9F5)),
            SizedBox(width: 9),
            Text(
              'Personal Assistant',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: onLanguage,
            icon: const Icon(Icons.language),
          ),
        ],
      ),
      body: SafeArea(child: pages[tab]),
      bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: onTab,
        backgroundColor: const Color(0xFF121E30),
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
  final ValueChanged<int> onOpen;

  const HomePage({
    super.key,
    required this.urdu,
    required this.onOpen,
  });

  String t(String en, String ur) => urdu ? ur : en;

  @override
  Widget build(BuildContext context) {
    final items = [
      [Icons.chat_bubble_outline, t('AI Chat', 'AI چیٹ'),
        t('Ask anything', 'کچھ بھی پوچھیں')],
      [Icons.mic_none, t('Voice Assistant', 'وائس اسسٹنٹ'),
        t('Talk to your assistant', 'آواز سے بات کریں')],
      [Icons.image_outlined, t('Image Studio', 'امیج اسٹوڈیو'),
        t('Create and edit images', 'تصاویر بنائیں اور ایڈٹ کریں')],
      [Icons.video_library_outlined, t('Video Studio', 'ویڈیو اسٹوڈیو'),
        t('Plan AI videos', 'AI ویڈیوز تیار کریں')],
      [Icons.search, t('Web Search', 'ویب سرچ'),
        t('Find information online', 'معلومات تلاش کریں')],
      [Icons.alarm, t('Reminders', 'یاد دہانیاں'),
        t('Remember important tasks', 'اہم کام یاد رکھیں')],
    ];

    return ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            gradient: const LinearGradient(
              colors: [Color(0xFF173C59), Color(0xFF14243A)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.auto_awesome,
                size: 34,
                color: Color(0xFF69D5FF),
              ),
              const SizedBox(height: 16),
              Text(
                t(
                  'Hello! How can I help you?',
                  'السلام علیکم! میں آپ کی کیا مدد کر سکتا ہوں؟',
                ),
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                t('Your personal AI workspace', 'آپ کا ذاتی AI اسسٹنٹ'),
                style: const TextStyle(color: Colors.white70),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(
          t('Your assistant tools', 'آپ کے اسسٹنٹ کے ٹولز'),
          style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: items.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.18,
          ),
          itemBuilder: (context, i) {
            return InkWell(
              onTap: () => onOpen(i),
              borderRadius: BorderRadius.circular(18),
              child: Container(
                padding: const EdgeInsets.all(15),
                decoration: BoxDecoration(
                  color: const Color(0xFF121E30),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFF24364D)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      items[i][0] as IconData,
                      color: const Color(0xFF62CFF8),
                      size: 28,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      items[i][1] as String,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      items[i][2] as String,
                      style: const TextStyle(
                        color: Colors.white60,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ],
    );
  }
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
            ? 'تصویر منتخب نہیں ہو سکی: $e'
            : 'Could not select image: $e',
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
            ? 'کنکشن کی خرابی: $e'
            : 'Connection error: $e',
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
    String? error;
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
          error = (data['error'] ?? 'Image generation failed').toString();
          serverImageOk = false;
        }
      } catch (e) {
        error = e.toString();
        serverImageOk = false;
      }
    }

    // 2) سرور ناکام ہو تو مفت سروس
    if (result == null) {
      try {
        result = await freeImage(prompt);
        free = result != null;
      } catch (e) {
        error = e.toString();
      }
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
            ? 'تصویر نہیں بن سکی: $error'
            : 'Image generation failed: $error',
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
            color: Color(0xFF62CFF8),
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
              color: const Color(0xFF172438),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF29415C)),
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
              fillColor: const Color(0xFF172438),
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
              backgroundColor: const Color(0xFF176B91),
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

  const ChatPage({super.key, required this.urdu});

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
      speechReady = await speech.initialize(
        onStatus: (status) {
          if ((status == 'done' || status == 'notListening') && mounted) {
            setState(() => listening = false);
          }
        },
        onError: (_) {
          if (mounted) setState(() => listening = false);
        },
      );
    }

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
          ? 'کنکشن کی خرابی: $e'
          : 'Connection error: $e';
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
    if (byVoice && ok && mounted) {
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
                  color: const Color(0xFF62CFF8),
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
                  color: Color(0xFF62CFF8),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: restoring
              ? const Center(child: CircularProgressIndicator())
              : messages.isEmpty
                  ? Center(
                      child: Text(
                        widget.urdu
                            ? 'یہاں اپنی گفتگو شروع کریں۔'
                            : 'Start a conversation here.',
                      ),
                    )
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
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 5),
                            padding: const EdgeInsets.all(12),
                            constraints: const BoxConstraints(maxWidth: 300),
                            decoration: BoxDecoration(
                              color: isUser
                                  ? const Color(0xFF174A68)
                                  : const Color(0xFF1B293D),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(messages[i]['text'] as String),
                                if (!isUser && !pending)
                                  Align(
                                    alignment: AlignmentDirectional.centerEnd,
                                    child: IconButton(
                                      onPressed: () => toggleSpeak(i),
                                      icon: Icon(
                                        speakingIndex == i
                                            ? Icons.stop_circle_outlined
                                            : Icons.volume_up_outlined,
                                        color: const Color(0xFF62CFF8),
                                      ),
                                    ),
                                  ),
                              ],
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
                      fillColor: const Color(0xFF172438),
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
          color: const Color(0xFF142238),
          child: ListTile(
            leading: const Icon(
              Icons.image,
              color: Color(0xFF62CFF8),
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

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          urdu ? 'سیٹنگز' : 'Settings',
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 14),
        Card(
          color: const Color(0xFF142238),
          child: ListTile(
            leading: const Icon(Icons.language, color: Color(0xFF62CFF8)),
            title: Text(urdu ? 'زبان تبدیل کریں' : 'Change language'),
            subtitle: const Text('Urdu / English'),
            trailing: const Icon(Icons.swap_horiz),
            onTap: onLanguage,
          ),
        ),
        Card(
          color: const Color(0xFF142238),
          child: ListTile(
            leading: const Icon(Icons.info_outline, color: Color(0xFF62CFF8)),
            title: Text(urdu ? 'ایپ کے بارے میں' : 'About'),
            subtitle: const Text('Personal Assistant'),
            onTap: () => showAboutDialog(
              context: context,
              applicationName: 'Personal Assistant',
              applicationVersion: '1.0.0',
              applicationIcon: const Icon(
                Icons.auto_awesome,
                color: Color(0xFF62CFF8),
                size: 40,
              ),
              children: [
                Text(
                  urdu
                      ? 'اردو اور انگریزی میں آپ کا ذاتی AI اسسٹنٹ۔\n\n'
                          '• چیٹ اور آواز سے سوال و جواب\n'
                          '• امیج اسٹوڈیو\n'
                          '• مترجم، خلاصہ اور تحریر میں مدد\n'
                          '• روزمرہ منصوبہ اور حوصلہ افزا بات\n'
                          '• ویکیپیڈیا سرچ'
                      : 'Your personal AI assistant in Urdu and English.\n\n'
                          '• Chat and voice Q&A\n'
                          '• Image Studio\n'
                          '• Translator, summarizer and writing helper\n'
                          '• Daily plan and daily motivation\n'
                          '• Wikipedia search',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

// ================= OTHER FEATURE PAGE =================

class FeaturePage extends StatelessWidget {
  final bool urdu;
  final int index;

  const FeaturePage({
    super.key,
    required this.urdu,
    required this.index,
  });

  @override
  Widget build(BuildContext context) {
    final titlesUr = [
      'AI چیٹ',
      'وائس اسسٹنٹ',
      'امیج اسٹوڈیو',
      'ویڈیو اسٹوڈیو',
      'ویب سرچ',
      'یاد دہانیاں',
    ];

    final titlesEn = [
      'AI Chat',
      'Voice Assistant',
      'Image Studio',
      'Video Studio',
      'Web Search',
      'Reminders',
    ];

    final icons = [
      Icons.chat,
      Icons.mic,
      Icons.image,
      Icons.video_library,
      Icons.search,
      Icons.alarm,
    ];

    final title = urdu ? titlesUr[index] : titlesEn[index];

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icons[index], size: 70, color: const Color(0xFF62CFF8)),
            const SizedBox(height: 20),
            Text(
              title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: () => Navigator.pop(context),
              icon: const Icon(Icons.arrow_back),
              label: Text(urdu ? 'واپس جائیں' : 'Go Back'),
            ),
          ],
        ),
      ),
    );
  }
}