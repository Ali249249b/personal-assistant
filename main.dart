// دوست — علی کا آواز والا مددگار
// بالکل مفت: آف لائن کمانڈز + چاہیں تو اپنی مفت Gemini API key سے ذہین جواب۔
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';

void main() => runApp(const DostApp());

const _green = Color(0xFF0B3D2E);
const _green2 = Color(0xFF14624A);
const _gold = Color(0xFFF2C14E);
const _cream = Color(0xFFFFF8EC);

class DostApp extends StatelessWidget {
  const DostApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'دوست',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'UrduFont',
        colorScheme: ColorScheme.fromSeed(seedColor: _green2),
        scaffoldBackgroundColor: _cream,
      ),
      home: const Directionality(
          textDirection: TextDirection.rtl, child: HomePage()),
    );
  }
}

class Msg {
  final String text;
  final bool mine;
  Msg(this.text, this.mine);
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  final _stt = SpeechToText();
  final _tts = FlutterTts();
  final _msgs = <Msg>[];
  final _scroll = ScrollController();
  bool _ready = false;
  bool _listening = false;
  bool _speaking = false;
  String _partial = '';
  String _locale = 'ur_PK';
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _init();
  }

  Future<void> _init() async {
    _ready = await _stt.initialize(
      onStatus: (s) {
        if (s == 'done' || s == 'notListening') {
          if (mounted) setState(() => _listening = false);
        }
      },
      onError: (_) {
        if (mounted) setState(() => _listening = false);
      },
    );
    final locales = await _stt.locales();
    if (!locales.any((l) => l.localeId.startsWith('ur'))) {
      _locale = 'en_US';
    }
    await _tts.setLanguage('ur-PK');
    await _tts.setSpeechRate(0.48);
    await _tts.setPitch(0.95);
    _tts.setStartHandler(() {
      if (mounted) setState(() => _speaking = true);
    });
    _tts.setCompletionHandler(() {
      if (mounted) setState(() => _speaking = false);
    });
    if (mounted) setState(() {});
    _say('السلام علیکم علی! میں آپ کا دوست ہوں۔ '
        'نیچے مائیک دبا کر بولیں، مثلاً: وقت کیا ہے، لطیفہ سناؤ، یا یوٹیوب کھولو۔');
  }

  @override
  void dispose() {
    _pulse.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _add(String text, bool mine) {
    setState(() => _msgs.add(Msg(text, mine)));
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut);
      }
    });
  }

  Future<void> _say(String text) async {
    _add(text, false);
    await _tts.stop();
    await _tts.speak(text);
  }

  Future<void> _toggleListen() async {
    if (_listening) {
      await _stt.stop();
      setState(() => _listening = false);
      return;
    }
    if (!_ready) {
      _ready = await _stt.initialize();
      if (!_ready) {
        _say('معذرت علی، مائیک کی اجازت نہیں ملی۔ '
            'فون کی سیٹنگز میں اس ایپ کو مائیک کی اجازت دے دیں۔');
        return;
      }
    }
    await _tts.stop();
    setState(() {
      _listening = true;
      _partial = '';
    });
    await _stt.listen(
      listenOptions: SpeechListenOptions(
        localeId: _locale,
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
      ),
      onResult: (r) {
        setState(() => _partial = r.recognizedWords);
        if (r.finalResult && r.recognizedWords.trim().isNotEmpty) {
          setState(() => _listening = false);
          _handle(r.recognizedWords.trim());
        }
      },
    );
  }

  Future<void> _handle(String raw) async {
    _add(raw, true);
    final reply = await Brain.answer(raw);
    if (reply != null) {
      await _say(reply);
      return;
    }
    // آف لائن کمانڈ نہ ملے تو Gemini (اگر key موجود ہو)
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getString('gemini_key') ?? '';
    if (key.isNotEmpty) {
      _add('سوچ رہا ہوں…', false);
      final ans = await Brain.gemini(key, raw);
      if (ans != null) {
        setState(() => _msgs.removeLast());
        await _say(ans);
        return;
      }
      setState(() => _msgs.removeLast());
    }
    await _say('معذرت علی، یہ بات سمجھ نہیں آئی۔ '
        'آپ کہہ سکتے ہیں: وقت کیا ہے، آج کی تاریخ، لطیفہ سناؤ، آیت سناؤ، '
        'حدیث سناؤ، یوٹیوب کھولو، یا یاد رکھو کہ کل بازار جانا ہے۔'
        '${key.isEmpty ? ' ذہین جوابوں کے لیے اوپر سیٹنگز میں اپنی مفت Gemini key بھی ڈال سکتے ہیں۔' : ''}');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        title: const Text('دوست — علی کا مددگار',
            style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            tooltip: 'سیٹنگز',
            onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                    builder: (_) => const Directionality(
                        textDirection: TextDirection.rtl,
                        child: SettingsPage()))),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scroll,
              padding: const EdgeInsets.all(14),
              itemCount: _msgs.length,
              itemBuilder: (_, i) {
                final m = _msgs[i];
                return Align(
                  alignment:
                      m.mine ? Alignment.centerLeft : Alignment.centerRight,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 10),
                    constraints: BoxConstraints(
                        maxWidth: MediaQuery.of(context).size.width * 0.82),
                    decoration: BoxDecoration(
                      color: m.mine ? _gold : Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: const [
                        BoxShadow(color: Colors.black12, blurRadius: 4)
                      ],
                    ),
                    child: Text(m.text,
                        style: const TextStyle(fontSize: 17, height: 1.7)),
                  ),
                );
              },
            ),
          ),
          if (_listening)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                  _partial.isEmpty ? 'سن رہا ہوں… بولیں علی' : _partial,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 17, color: _green2)),
            ),
          const SizedBox(height: 10),
          AnimatedBuilder(
            animation: _pulse,
            builder: (_, child) {
              final active = _listening || _speaking;
              final scale = active ? 1 + _pulse.value * 0.10 : 1.0;
              return Transform.scale(scale: scale, child: child);
            },
            child: GestureDetector(
              onTap: _toggleListen,
              child: Container(
                width: 104,
                height: 104,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: _listening
                        ? [Colors.red.shade400, Colors.red.shade700]
                        : [_green2, _green],
                  ),
                  border: Border.all(color: _gold, width: 4),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 12)
                  ],
                ),
                child: Icon(_listening ? Icons.stop : Icons.mic,
                    size: 52, color: Colors.white),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
              _listening
                  ? 'روکنے کے لیے دوبارہ دبائیں'
                  : _speaking
                      ? 'دوست بول رہا ہے…'
                      : 'مائیک دبا کر بولیں',
              style: const TextStyle(fontSize: 15, color: Colors.black54)),
          const SizedBox(height: 18),
        ],
      ),
    );
  }
}

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});
  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _ctrl = TextEditingController();
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance()
        .then((p) => _ctrl.text = p.getString('gemini_key') ?? '');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
          backgroundColor: _green,
          foregroundColor: Colors.white,
          title: const Text('سیٹنگز')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text('ذہین جواب (اختیاری، بالکل مفت)',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text(
              'بغیر key کے بھی ایپ پوری چلتی ہے۔ اگر آپ چاہتے ہیں کہ دوست ہر سوال کا ذہین جواب دے، تو Google AI Studio (aistudio.google.com) سے مفت Gemini API key بنا کر یہاں ڈال دیں۔ key صرف آپ کے فون میں رہتی ہے۔',
              style: TextStyle(fontSize: 16, height: 1.8)),
          const SizedBox(height: 14),
          TextField(
            controller: _ctrl,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
                labelText: 'Gemini API key',
                border: OutlineInputBorder()),
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _green2),
            onPressed: () async {
              final p = await SharedPreferences.getInstance();
              await p.setString('gemini_key', _ctrl.text.trim());
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('محفوظ ہو گئی')));
                Navigator.pop(context);
              }
            },
            child: const Text('محفوظ کریں', style: TextStyle(fontSize: 17)),
          ),
          const SizedBox(height: 28),
          const Text('آواز کی کمانڈز',
              style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text(
              '• وقت کیا ہے؟ / آج کی تاریخ\n'
              '• لطیفہ سناؤ\n'
              '• آیت سناؤ / حدیث سناؤ / قول سناؤ\n'
              '• پانچ جمع تین کتنے ہوئے؟ (جمع، تفریق، ضرب، تقسیم)\n'
              '• یاد رکھو کہ کل بازار جانا ہے\n'
              '• میری یاد دہانیاں بتاؤ\n'
              '• یوٹیوب کھولو / واٹس ایپ کھولو / فیس بک کھولو / گوگل کھولو\n'
              '• کال کرو 0300… / پیغام بھیجو\n'
              '• تم کون ہو؟ / شکریہ / خدا حافظ',
              style: TextStyle(fontSize: 16, height: 1.9)),
        ],
      ),
    );
  }
}

/// آف لائن دماغ — کوئی انٹرنیٹ، کوئی خرچ نہیں۔
class Brain {
  static final _rnd = math.Random();

  static const _jokes = [
    'استاد: بچو، بتاؤ سب سے تیز کیا ہے؟ شاگرد: سر، بجلی کا بل! آتے ہی سب کو ہلا دیتا ہے۔',
    'ایک آدمی ڈاکٹر کے پاس گیا: ڈاکٹر صاحب، مجھے بھولنے کی بیماری ہے۔ ڈاکٹر: کب سے ہے؟ آدمی: کیا کب سے؟',
    'بیوی: سنو، میں نے خواب میں دیکھا تم نے مجھے سونے کا ہار دیا۔ شوہر: اچھا، تو پھر سو جاؤ، شاید پورا سیٹ مل جائے۔',
    'ٹیچر: اگر تمہارے پاس دس آم ہوں اور میں تین لے لوں تو کیا بچے گا؟ بچہ: سر، جھگڑا بچے گا!',
    'دوست: یار میرا فون پانی میں گر گیا۔ دوسرا: پھر؟ پہلا: اب کالز بھی واٹر پروف آتی ہیں!',
  ];

  static const _ayat = [
    'إِنَّ مَعَ الْعُسْرِ يُسْرًا — بے شک مشکل کے ساتھ آسانی ہے۔ (سورة الشرح: ٦)',
    'وَقُل رَّبِّ زِدْنِي عِلْمًا — اور کہو: اے میرے رب! میرے علم میں اضافہ فرما۔ (سورة طٰہٰ: ١١٤)',
    'إِنَّ اللَّهَ مَعَ الصَّابِرِينَ — بے شک اللہ صبر کرنے والوں کے ساتھ ہے۔ (سورة البقرة: ١٥٣)',
    'فَاذْكُرُونِي أَذْكُرْكُمْ وَاشْكُرُوا لِي — تم مجھے یاد کرو، میں تمہیں یاد کروں گا، اور میرا شکر ادا کرو۔ (سورة البقرة: ١٥٢)',
    'وَمَن يَتَّقِ اللَّهَ يَجْعَل لَّهُ مَخْرَجًا — جو اللہ سے ڈرتا ہے، اللہ اس کے لیے نکلنے کا راستہ بنا دیتا ہے۔ (سورة الطلاق: ٢)',
  ];

  static const _hadees = [
    'رسول اللہ ﷺ نے فرمایا: تم میں بہترین وہ ہے جو قرآن سیکھے اور سکھائے۔ (صحیح البخاری)',
    'رسول اللہ ﷺ نے فرمایا: اعمال کا دارومدار نیتوں پر ہے۔ (صحیح البخاری و مسلم)',
    'رسول اللہ ﷺ نے فرمایا: جو اللہ اور آخرت کے دن پر ایمان رکھتا ہے، وہ اچھی بات کہے یا خاموش رہے۔ (صحیح البخاری و مسلم)',
    'رسول اللہ ﷺ نے فرمایا: صفائی نصف ایمان ہے۔ (صحیح مسلم)',
    'رسول اللہ ﷺ نے فرمایا: تم میں سے کوئی اس وقت تک مومن نہیں ہو سکتا جب تک اپنے بھائی کے لیے وہی پسند نہ کرے جو اپنے لیے پسند کرتا ہے۔ (صحیح البخاری و مسلم)',
  ];

  static const _aqwal = [
    'حضرت علی رضی اللہ عنہ کا قول ہے: علم مال سے بہتر ہے، علم تمہاری حفاظت کرتا ہے اور تم مال کی حفاظت کرتے ہو۔',
    'امام غزالی رحمہ اللہ فرماتے ہیں: علم بغیر عمل کے دیوانگی ہے۔',
    'شیخ سعدی رحمہ اللہ فرماتے ہیں: نرمی سے وہ کام ہو جاتا ہے جو سختی سے نہیں ہوتا۔',
    'علامہ اقبال رحمہ اللہ فرماتے ہیں: خودی کو کر بلند اتنا کہ ہر تقدیر سے پہلے، خدا بندے سے خود پوچھے بتا تیری رضا کیا ہے۔',
    'حضرت حسن بصری رحمہ اللہ فرماتے ہیں: دنیا تین دن ہے، کل جو گزر گیا، آج جو عمل کا دن ہے، اور کل جس کی امید ہے۔',
  ];

  static const _urduNums = {
    'صفر': 0, 'ایک': 1, 'دو': 2, 'تین': 3, 'چار': 4, 'پانچ': 5,
    'چھ': 6, 'سات': 7, 'آٹھ': 8, 'نو': 9, 'دس': 10,
    'گیارہ': 11, 'بارہ': 12, 'تیرہ': 13, 'چودہ': 14, 'پندرہ': 15,
    'سولہ': 16, 'سترہ': 17, 'اٹھارہ': 18, 'انیس': 19, 'بیس': 20,
    'تیس': 30, 'چالیس': 40, 'پچاس': 50, 'ساٹھ': 60, 'ستر': 70,
    'اسی': 80, 'نوے': 90, 'سو': 100,
  };

  static double? _num(String s) {
    final cleaned = s.replaceAll(RegExp(r'[^0-9.]'), '');
    if (cleaned.isNotEmpty) return double.tryParse(cleaned);
    return _urduNums[s.trim()]?.toDouble();
  }

  static String _fmt(double v) =>
      v == v.roundToDouble() ? v.toInt().toString() : v.toStringAsFixed(2);

  static Future<String?> answer(String raw) async {
    final t = raw.toLowerCase().trim();
    bool has(List<String> ws) => ws.any(t.contains);

    // سلام / حال
    if (has(['سلام', 'salam', 'assalam'])) {
      return 'وعلیکم السلام علی! کیسے ہیں آپ؟ میں حاضر ہوں، حکم کریں۔';
    }
    if (has(['کیسے ہو', 'کیسا ہے', 'حال', 'kaise ho'])) {
      return 'الحمدللہ علی، میں بالکل ٹھیک ہوں۔ آپ سنائیں، آج کیا خدمت کروں؟';
    }
    if (has(['تم کون', 'آپ کون', 'نام کیا', 'tum kon'])) {
      return 'میں دوست ہوں، علی کا آواز والا مددگار۔ میں آپ کی آواز سن کر کام کرتا ہوں، بالکل مفت۔';
    }
    if (has(['شکریہ', 'shukriya', 'thank'])) {
      return 'خوش آمدید علی! آپ کی خدمت میری خوشی ہے۔';
    }
    if (has(['خدا حافظ', 'اللہ حافظ', 'bye'])) {
      return 'اللہ حافظ علی! اپنا خیال رکھیے گا۔ جب ضرورت ہو، مائیک دبا کر بلا لیجیے گا۔';
    }

    // وقت / تاریخ
    final now = DateTime.now();
    if (has(['وقت', 'ٹائم', 'time', 'waqt', 'بجے ہیں'])) {
      final h = now.hour % 12 == 0 ? 12 : now.hour % 12;
      final period = now.hour < 12 ? 'صبح' : (now.hour < 17 ? 'دوپہر' : (now.hour < 20 ? 'شام' : 'رات'));
      return 'علی، اس وقت $period کے $h بج کر ${now.minute} منٹ ہوئے ہیں۔';
    }
    if (has(['تاریخ', 'آج کیا دن', 'date', 'tareekh'])) {
      const days = ['پیر', 'منگل', 'بدھ', 'جمعرات', 'جمعہ', 'ہفتہ', 'اتوار'];
      const months = ['جنوری','فروری','مارچ','اپریل','مئی','جون','جولائی','اگست','ستمبر','اکتوبر','نومبر','دسمبر'];
      return 'آج ${days[now.weekday - 1]} ہے، ${now.day} ${months[now.month - 1]} ${now.year}۔';
    }

    // لطیفہ / آیت / حدیث / قول
    if (has(['لطیفہ', 'latifa', 'joke', 'ہنساؤ'])) {
      return _jokes[_rnd.nextInt(_jokes.length)];
    }
    if (has(['آیت', 'ayat', 'قرآن'])) {
      return _ayat[_rnd.nextInt(_ayat.length)];
    }
    if (has(['حدیث', 'hadees', 'hadith'])) {
      return _hadees[_rnd.nextInt(_hadees.length)];
    }
    if (has(['قول', 'aqwal', 'دانا'])) {
      return _aqwal[_rnd.nextInt(_aqwal.length)];
    }

    // یاد دہانی
    final prefs = await SharedPreferences.getInstance();
    if (has(['یاد رکھو', 'یاد دہانی لکھ', 'نوٹ کرو', 'yaad rakho'])) {
      var note = raw
          .replaceAll(RegExp(r'یاد رکھو|یاد دہانی لکھو|نوٹ کرو|کہ'), '')
          .trim();
      if (note.isEmpty) note = raw;
      final notes = prefs.getStringList('notes') ?? [];
      notes.add(note);
      await prefs.setStringList('notes', notes);
      return 'ٹھیک ہے علی، یاد رکھ لیا: $note';
    }
    if (has(['یاد دہانیاں', 'نوٹ بتاؤ', 'یاد ہے'])) {
      final notes = prefs.getStringList('notes') ?? [];
      if (notes.isEmpty) return 'علی، ابھی کوئی یاد دہانی محفوظ نہیں ہے۔';
      return 'آپ کی یاد دہانیاں یہ ہیں: ${notes.join('۔ ')}';
    }
    if (has(['یاد دہانیاں ختم', 'نوٹ مٹا'])) {
      await prefs.remove('notes');
      return 'تمام یاد دہانیاں ختم کر دیں، علی۔';
    }

    // ایپس کھولنا
    final apps = <String, List<String>>{
      'https://www.youtube.com': ['یوٹیوب', 'youtube'],
      'https://wa.me/': ['واٹس ایپ', 'whatsapp'],
      'https://www.facebook.com': ['فیس بک', 'facebook'],
      'https://www.google.com': ['گوگل', 'google', 'کروم', 'chrome'],
      'https://www.tiktok.com': ['ٹک ٹاک', 'tiktok'],
    };
    if (has(['کھولو', 'کھول', 'چلاؤ', 'open', 'kholo'])) {
      for (final e in apps.entries) {
        if (e.value.any(t.contains)) {
          final ok = await launchUrl(Uri.parse(e.key),
              mode: LaunchMode.externalApplication);
          return ok ? 'جی علی، کھول دیا ہے۔' : 'معذرت علی، کھل نہیں سکی۔';
        }
      }
    }

    // کال / پیغام
    final digits = raw.replaceAll(RegExp(r'[^0-9+]'), '');
    if (has(['کال کرو', 'کال ملاؤ', 'call'])) {
      if (digits.length >= 7) {
        await launchUrl(Uri.parse('tel:$digits'));
        return 'جی علی، کال ملا رہا ہوں۔';
      }
      return 'علی، نمبر بھی بول دیں، مثلاً: کال کرو صفر تین سو…';
    }
    if (has(['پیغام بھیجو', 'میسج بھیجو', 'sms'])) {
      if (digits.length >= 7) {
        await launchUrl(Uri.parse('sms:$digits'));
        return 'جی علی، پیغام کی اسکرین کھول دی ہے۔';
      }
      return 'علی، کس نمبر پر پیغام بھیجنا ہے؟ نمبر بول دیں۔';
    }

    // حساب
    final mathReply = _math(t);
    if (mathReply != null) return mathReply;

    return null;
  }

  static String? _math(String t) {
    final ops = <String, String>{
      'جمع': '+', 'plus': '+', '+': '+',
      'تفریق': '-', 'minus': '-', 'منفی': '-',
      'ضرب': '×', 'multiply': '×', 'گنا': '×',
      'تقسیم': '÷', 'divide': '÷',
    };
    for (final e in ops.entries) {
      if (!t.contains(e.key)) continue;
      final parts = t.split(e.key);
      if (parts.length != 2) continue;
      final a = _num(parts[0].trim().split(' ').last);
      final b = _num(parts[1].trim().split(' ').first);
      if (a == null || b == null) continue;
      double r;
      switch (e.value) {
        case '+':
          r = a + b;
          break;
        case '-':
          r = a - b;
          break;
        case '×':
          r = a * b;
          break;
        default:
          if (b == 0) return 'علی، صفر سے تقسیم نہیں ہو سکتی۔';
          r = a / b;
      }
      return '${_fmt(a)} ${e.value} ${_fmt(b)} برابر ہے ${_fmt(r)}۔';
    }
    return null;
  }

  /// اختیاری: علی کی اپنی مفت Gemini key سے ذہین جواب۔
  static Future<String?> gemini(String key, String question) async {
    try {
      final res = await http
          .post(
            Uri.parse(
                'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.0-flash:generateContent?key=$key'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode({
              'contents': [
                {
                  'parts': [
                    {
                      'text':
                          'آپ "دوست" ہیں، علی کے آواز والے مددگار۔ ہمیشہ اردو رسم الخط میں، مختصر اور پیار بھرے انداز میں جواب دیں، علی کہہ کر بلائیں۔ سوال: $question'
                    }
                  ]
                }
              ]
            }),
          )
          .timeout(const Duration(seconds: 25));
      if (res.statusCode != 200) return null;
      final data = jsonDecode(res.body) as Map<String, dynamic>;
      final text = data['candidates']?[0]?['content']?['parts']?[0]?['text']
          as String?;
      return text?.replaceAll('*', '').trim();
    } catch (_) {
      return null;
    }
  }
}
