// دوست v3.4.1 — علی کا آواز والا مددگار (MYRA جیسی خصوصیات، بالکل مفت)
// آف لائن کمانڈز + اپنی مفت Gemini key سے ذہین گفتگو اور کیمرہ نظر۔
// key صرف فون میں رہتی ہے، کوڈ میں کہیں نہیں لکھی۔
import 'dart:async';
import 'dart:io' as io;
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:url_launcher/url_launcher.dart';

/// محفوظ طریقے سے محفوظ شدہ قدر پڑھیں — پرانی قدر کی قسم بدل گئی ہو
/// تو ایپ گرنے کے بجائے طے شدہ قدر استعمال ہوگی۔
bool _prefsBool(SharedPreferences p, String key, bool fallback) {
  try {
    final v = p.get(key);
    return v is bool ? v : fallback;
  } catch (_) {
    return fallback;
  }
}

String _prefsString(SharedPreferences p, String key, String fallback) {
  try {
    final v = p.get(key);
    return v is String ? v : fallback;
  } catch (_) {
    return fallback;
  }
}

double _prefsDouble(SharedPreferences p, String key, double fallback) {
  try {
    final v = p.get(key);
    return v is num ? v.toDouble() : fallback;
  } catch (_) {
    return fallback;
  }
}


/// ============ زبانیں (32) ============
/// چنی ہوئی زبان فون میں محفوظ رہتی ہے۔ انٹرفیس، سننا، بولنا اور
/// Gemini کا جواب — سب اسی زبان میں ہوتے ہیں جہاں ممکن ہو۔
class AppLang {
  final String code, native, english, stt, tts, female, male, sample;
  final List<String> ui;
  const AppLang(this.code, this.native, this.english, this.stt, this.tts,
      this.female, this.male, this.sample, this.ui);
  String t(String key) {
    final i = _uiKeys.indexOf(key);
    if (i < 0 || i >= ui.length) return key;
    return ui[i];
  }
  bool get rtl => const ['ur','ar','ps','sd','fa'].contains(code);
}

const _uiKeys = ['home','scan','memories','chat','settings','music','study',
  'journal','weather','today','mood','listening','speaking','thinking',
  'tapMic','howHelp','language','battery'];

const _langs = <AppLang>[
  AppLang('ur','اردو','Urdu','ur_PK','ur-PK','ur-PK-UzmaNeural','ur-PK-AsadNeural','السلام علیکم علی، میں آپ کا دوست ہوں',['مرکزی','اسکین','یادیں','چیٹ','سیٹنگز','موسیقی','پڑھائی','جرنل','موسم','آج','مزاج','سن رہا ہوں…','بول رہا ہوں…','سوچ رہا ہوں…','مائیک دبا کر بولیں','میں آپ کی کیا مدد کروں؟','زبان','بیٹری']),
  AppLang('hi','हिन्दी','Hindi','hi_IN','hi-IN','hi-IN-SwaraNeural','hi-IN-MadhurNeural','नमस्ते अली, मैं आपका दोस्त हूँ',['होम','स्कैन','यादें','चैट','सेटिंग्स','संगीत','पढ़ाई','जर्नल','मौसम','आज','मूड','सुन रहा हूँ…','बोल रहा हूँ…','सोच रहा हूँ…','माइक दबाकर बोलें','मैं आपकी कैसे मदद करूँ?','भाषा','बैटरी']),
  AppLang('en','English','English','en_US','en-US','en-US-AriaNeural','en-US-GuyNeural','Hello Ali, I am your Dost',['Home','Scan','Memories','Chat','Settings','Music','Study','Journal','Weather','Today','Mood','Listening…','Speaking…','Thinking…','Tap mic and speak','How can I help you?','Language','Battery']),
  AppLang('ar','العربية','Arabic','ar_SA','ar-SA','ar-SA-ZariyahNeural','ar-SA-HamedNeural','السلام عليكم علي، أنا صديقك',['الرئيسية','مسح','الذكريات','محادثة','الإعدادات','موسيقى','دراسة','يوميات','الطقس','اليوم','المزاج','أستمع…','أتحدث…','أفكر…','اضغط الميكروفون وتحدث','كيف أستطيع مساعدتك؟','اللغة','البطارية']),
  AppLang('pa','ਪੰਜਾਬੀ','Punjabi','pa_IN','pa-IN','pa-IN-VaaniNeural','pa-IN-OjasNeural','ਸਤਿ ਸ੍ਰੀ ਅਕਾਲ ਅਲੀ, ਮੈਂ ਤੁਹਾਡਾ ਦੋਸਤ ਹਾਂ',['ਘਰ','ਸਕੈਨ','ਯਾਦਾਂ','ਚੈਟ','ਸੈਟਿੰਗਾਂ','ਸੰਗੀਤ','ਪੜ੍ਹਾਈ','ਜਰਨਲ','ਮੌਸਮ','ਅੱਜ','ਮੂਡ','ਸੁਣ ਰਿਹਾ ਹਾਂ…','ਬੋਲ ਰਿਹਾ ਹਾਂ…','ਸੋਚ ਰਿਹਾ ਹਾਂ…','ਮਾਈਕ ਦਬਾ ਕੇ ਬੋਲੋ','ਮੈਂ ਤੁਹਾਡੀ ਕਿਵੇਂ ਮਦਦ ਕਰਾਂ?','ਭਾਸ਼ਾ','ਬੈਟਰੀ']),
  AppLang('ps','پښتو','Pashto','ps_AF','ps-AF','ps-AF-LatifaNeural','ps-AF-GulNawazNeural','السلام علیکم علي، زه ستا دوست یم',['کور','سکین','یادښتونه','چیټ','تنظیمات','موسیقي','زده کړه','ژورنال','هوا','نن','مزاج','اورېږم…','غږېږم…','فکر کوم…','مایک کېکاږئ او وغږېږئ','څنګه مرسته کولای شم؟','ژبه','بیټرۍ']),
  // سندھی کی Microsoft آواز ابھی نہیں، اس لیے اردو آواز متبادل ہے۔
  AppLang('sd','سنڌي','Sindhi','sd_PK','ur-PK','ur-PK-UzmaNeural','ur-PK-AsadNeural','السلام عليڪم علي، مان توهان جو دوست آهيان',['گھر','اسڪين','يادون','چيٽ','سيٽنگون','موسيقي','پڙهائي','جرنل','موسم','اڄ','مزاج','ٻڌي رهيو آهيان…','ڳالهائي رهيو آهيان…','سوچي رهيو آهيان…','مائڪ دٻائي ڳالهايو','مان توهان جي ڪيئن مدد ڪريان؟','ٻولي','بيٽري']),
  AppLang('bn','বাংলা','Bengali','bn_IN','bn-IN','bn-IN-TanishaaNeural','bn-IN-BashkarNeural','হ্যালো আলি, আমি তোমার বন্ধু',['হোম','স্ক্যান','স্মৃতি','চ্যাট','সেটিংস','সংগীত','পড়াশোনা','জার্নাল','আবহাওয়া','আজ','মেজাজ','শুনছি…','বলছি…','ভাবছি…','মাইক চেপে বলুন','আমি কীভাবে সাহায্য করতে পারি?','ভাষা','ব্যাটারি']),
  AppLang('tr','Türkçe','Turkish','tr_TR','tr-TR','tr-TR-EmelNeural','tr-TR-AhmetNeural','Merhaba Ali, ben senin Dostunum',['Ana Sayfa','Tara','Anılar','Sohbet','Ayarlar','Müzik','Çalışma','Günlük','Hava Durumu','Bugün','Ruh Hali','Dinliyorum…','Konuşuyorum…','Düşünüyorum…','Mikrofona basıp konuşun','Size nasıl yardım edebilirim?','Dil','Pil']),
  AppLang('fa','فارسی','Persian','fa_IR','fa-IR','fa-IR-DilaraNeural','fa-IR-FaridNeural','سلام علی، من دوست تو هستم',['خانه','اسکن','خاطرات','گفتگو','تنظیمات','موسیقی','مطالعه','دفترچه','آب‌وهوا','امروز','حال‌وهوا','گوش می‌دهم…','صحبت می‌کنم…','فکر می‌کنم…','میکروفون را بزنید و صحبت کنید','چطور می‌توانم کمک کنم؟','زبان','باتری']),
  AppLang('fr','Français','French','fr_FR','fr-FR','fr-FR-DeniseNeural','fr-FR-HenriNeural','Bonjour Ali, je suis ton Dost',['Accueil','Scanner','Souvenirs','Discussion','Réglages','Musique','Étude','Journal','Météo',"Aujourd'hui",'Humeur',"J'écoute…",'Je parle…','Je réfléchis…','Appuyez sur le micro et parlez','Comment puis-je vous aider ?','Langue','Batterie']),
  AppLang('de','Deutsch','German','de_DE','de-DE','de-DE-KatjaNeural','de-DE-ConradNeural','Hallo Ali, ich bin dein Dost',['Start','Scannen','Erinnerungen','Chat','Einstellungen','Musik','Lernen','Tagebuch','Wetter','Heute','Stimmung','Ich höre zu…','Ich spreche…','Ich denke nach…','Mikrofon tippen und sprechen','Wie kann ich helfen?','Sprache','Akku']),
  AppLang('es','Español','Spanish','es_ES','es-ES','es-ES-ElviraNeural','es-ES-AlvaroNeural','Hola Ali, soy tu Dost',['Inicio','Escanear','Recuerdos','Chat','Ajustes','Música','Estudio','Diario','Clima','Hoy','Ánimo','Escuchando…','Hablando…','Pensando…','Toca el micrófono y habla','¿Cómo puedo ayudarte?','Idioma','Batería']),
  AppLang('it','Italiano','Italian','it_IT','it-IT','it-IT-ElsaNeural','it-IT-DiegoNeural','Ciao Ali, sono il tuo Dost',['Home','Scansione','Ricordi','Chat','Impostazioni','Musica','Studio','Diario','Meteo','Oggi','Umore','Ascolto…','Parlo…','Penso…','Tocca il microfono e parla','Come posso aiutarti?','Lingua','Batteria']),
  AppLang('pt','Português','Portuguese','pt_PT','pt-PT','pt-PT-RaquelNeural','pt-PT-DuarteNeural','Olá Ali, sou o teu Dost',['Início','Digitalizar','Memórias','Chat','Definições','Música','Estudo','Diário','Tempo','Hoje','Humor','Ouvindo…','Falando…','Pensando…','Toque no microfone e fale','Como posso ajudar?','Idioma','Bateria']),
  AppLang('ru','Русский','Russian','ru_RU','ru-RU','ru-RU-SvetlanaNeural','ru-RU-DmitryNeural','Привет Али, я твой Дост',['Главная','Сканировать','Воспоминания','Чат','Настройки','Музыка','Учёба','Дневник','Погода','Сегодня','Настроение','Слушаю…','Говорю…','Думаю…','Нажмите микрофон и говорите','Чем могу помочь?','Язык','Батарея']),
  AppLang('zh','中文','Chinese','zh_CN','zh-CN','zh-CN-XiaoxiaoNeural','zh-CN-YunyangNeural','你好阿里，我是你的朋友 Dost',['主页','扫描','记忆','聊天','设置','音乐','学习','日记','天气','今天','心情','正在听…','正在说…','正在思考…','点麦克风说话','我能帮你什么？','语言','电池']),
  AppLang('ja','日本語','Japanese','ja_JP','ja-JP','ja-JP-NanamiNeural','ja-JP-KeitaNeural','こんにちはアリ、私はあなたのドストです',['ホーム','スキャン','メモリー','チャット','設定','音楽','勉強','日記','天気','今日','気分','聞いています…','話しています…','考えています…','マイクを押して話してください','何をお手伝いしましょうか？','言語','バッテリー']),
  AppLang('ko','한국어','Korean','ko_KR','ko-KR','ko-KR-SunHiNeural','ko-KR-InJoonNeural','안녕 알리, 나는 너의 도스트야',['홈','스캔','기억','채팅','설정','음악','공부','일기','날씨','오늘','기분','듣고 있어요…','말하고 있어요…','생각 중이에요…','마이크를 누르고 말하세요','무엇을 도와드릴까요?','언어','배터리']),
  AppLang('id','Bahasa Indonesia','Indonesian','id_ID','id-ID','id-ID-GadisNeural','id-ID-ArdiNeural','Halo Ali, saya Dost kamu',['Beranda','Pindai','Kenangan','Obrolan','Pengaturan','Musik','Belajar','Jurnal','Cuaca','Hari Ini','Suasana','Mendengarkan…','Berbicara…','Berpikir…','Ketuk mikrofon dan bicara','Bagaimana saya bisa membantu?','Bahasa','Baterai']),
  AppLang('ms','Bahasa Melayu','Malay','ms_MY','ms-MY','ms-MY-YasminNeural','ms-MY-OsmanNeural','Hai Ali, saya Dost anda',['Laman Utama','Imbas','Memori','Sembang','Tetapan','Muzik','Belajar','Jurnal','Cuaca','Hari Ini','Perasaan','Mendengar…','Bercakap…','Berfikir…','Ketik mikrofon dan bercakap','Bagaimana saya boleh membantu?','Bahasa','Bateri']),
  AppLang('th','ไทย','Thai','th_TH','th-TH','th-TH-PremwadeeNeural','th-TH-NiwatNeural','สวัสดีอาลี ฉันคือดอสต์ของคุณ',['หน้าแรก','สแกน','ความทรงจำ','แชท','การตั้งค่า','เพลง','เรียน','บันทึก','อากาศ','วันนี้','อารมณ์','กำลังฟัง…','กำลังพูด…','กำลังคิด…','แตะไมค์แล้วพูด','ฉันช่วยอะไรได้บ้าง?','ภาษา','แบตเตอรี่']),
  AppLang('vi','Tiếng Việt','Vietnamese','vi_VN','vi-VN','vi-VN-HoaiMyNeural','vi-VN-NamMinhNeural','Xin chào Ali, tôi là Dost của bạn',['Trang chủ','Quét','Ký ức','Trò chuyện','Cài đặt','Âm nhạc','Học tập','Nhật ký','Thời tiết','Hôm nay','Tâm trạng','Đang nghe…','Đang nói…','Đang nghĩ…','Chạm mic và nói','Tôi có thể giúp gì?','Ngôn ngữ','Pin']),
  AppLang('ta','தமிழ்','Tamil','ta_IN','ta-IN','ta-IN-PallaviNeural','ta-IN-ValluvarNeural','வணக்கம் அலி, நான் உங்கள் தோஸ்த்',['முகப்பு','ஸ்கேன்','நினைவுகள்','அரட்டை','அமைப்புகள்','இசை','படிப்பு','நாட்குறிப்பு','வானிலை','இன்று','மனநிலை','கேட்கிறேன்…','பேசுகிறேன்…','யோசிக்கிறேன்…','மைக்கைத் தட்டிப் பேசுங்கள்','நான் எப்படி உதவ முடியும்?','மொழி','பேட்டரி']),
  AppLang('te','తెలుగు','Telugu','te_IN','te-IN','te-IN-ShrutiNeural','te-IN-MohanNeural','హలో అలీ, నేను మీ దోస్త్‌ని',['హోమ్','స్కాన్','జ్ఞాపకాలు','చాట్','సెట్టింగ్‌లు','సంగీతం','చదువు','జర్నల్','వాతావరణం','ఈరోజు','మూడ్','వింటున్నాను…','మాట్లాడుతున్నాను…','ఆలోచిస్తున్నాను…','మైక్ నొక్కి మాట్లాడండి','నేను ఎలా సహాయం చేయగలను?','భాష','బ్యాటరీ']),
  AppLang('mr','मराठी','Marathi','mr_IN','mr-IN','mr-IN-AarohiNeural','mr-IN-ManoharNeural','नमस्कार अली, मी तुमचा दोस्त आहे',['होम','स्कॅन','आठवणी','चॅट','सेटिंग्ज','संगीत','अभ्यास','जर्नल','हवामान','आज','मूड','ऐकत आहे…','बोलत आहे…','विचार करत आहे…','माइक दाबून बोला','मी कशी मदत करू?','भाषा','बॅटरी']),
  AppLang('gu','ગુજરાતી','Gujarati','gu_IN','gu-IN','gu-IN-DhwaniNeural','gu-IN-NiranjanNeural','નમસ્તે અલી, હું તમારો દોસ્ત છું',['હોમ','સ્કેન','યાદો','ચેટ','સેટિંગ્સ','સંગીત','અભ્યાસ','જર્નલ','હવામાન','આજે','મૂડ','સાંભળું છું…','બોલું છું…','વિચારું છું…','માઇક દબાવીને બોલો','હું કેવી રીતે મદદ કરી શકું?','ભાષા','બેટરી']),
  AppLang('kn','ಕನ್ನಡ','Kannada','kn_IN','kn-IN','kn-IN-SapnaNeural','kn-IN-GaganNeural','ಹಲೋ ಅಲಿ, ನಾನು ನಿಮ್ಮ ದೋಸ್ತ್',['ಹೋಮ್','ಸ್ಕ್ಯಾನ್','ನೆನಪುಗಳು','ಚಾಟ್','ಸೆಟ್ಟಿಂಗ್‌ಗಳು','ಸಂಗೀತ','ಅಧ್ಯಯನ','ಜರ್ನಲ್','ಹವಾಮಾನ','ಇಂದು','ಮನಸ್ಥಿತಿ','ಕೇಳುತ್ತಿದ್ದೇನೆ…','ಮಾತನಾಡುತ್ತಿದ್ದೇನೆ…','ಯೋಚಿಸುತ್ತಿದ್ದೇನೆ…','ಮೈಕ್ ಒತ್ತಿ ಮಾತನಾಡಿ','ನಾನು ಹೇಗೆ ಸಹಾಯ ಮಾಡಬಹುದು?','ಭಾಷೆ','ಬ್ಯಾಟರಿ']),
  AppLang('ml','മലയാളം','Malayalam','ml_IN','ml-IN','ml-IN-SobhanaNeural','ml-IN-MidhunNeural','ഹലോ അലി, ഞാൻ നിങ്ങളുടെ ദോസ്താണ്',['ഹോം','സ്കാൻ','ഓർമ്മകൾ','ചാറ്റ്','ക്രമീകരണങ്ങൾ','സംഗീതം','പഠനം','ജേണൽ','കാലാവസ്ഥ','ഇന്ന്','മാനസികാവസ്ഥ','കേൾക്കുന്നു…','സംസാരിക്കുന്നു…','ചിന്തിക്കുന്നു…','മൈക്ക് അമർത്തി സംസാരിക്കുക','ഞാൻ എങ്ങനെ സഹായിക്കാം?','ഭാഷ','ബാറ്ററി']),
  AppLang('ne','नेपाली','Nepali','ne_NP','ne-NP','ne-NP-HemkalaNeural','ne-NP-SagarNeural','नमस्ते अली, म तपाईंको दोस्त हुँ',['गृह','स्क्यान','सम्झनाहरू','च्याट','सेटिङहरू','संगीत','अध्ययन','जर्नल','मौसम','आज','मूड','सुन्दैछु…','बोल्दैछु…','सोच्दैछु…','माइक थिचेर बोल्नुहोस्','म कसरी मद्दत गर्न सक्छु?','भाषा','ब्याट्री']),
  AppLang('uz',"O'zbek",'Uzbek','uz_UZ','uz-UZ','uz-UZ-MadinaNeural','uz-UZ-SardorNeural',"Salom Ali, men sizning Dostingizman",['Bosh sahifa','Skaner','Xotiralar','Chat','Sozlamalar','Musiqa',"O'qish",'Jurnal','Ob-havo','Bugun','Kayfiyat','Tinglayapman…','Gapirayapman…',"O'ylayapman…",'Mikrofonni bosib gapiring','Qanday yordam bera olaman?','Til','Batareya']),
  AppLang('kk','Қазақша','Kazakh','kk_KZ','kk-KZ','kk-KZ-AigulNeural','kk-KZ-DauletNeural','Сәлем Али, мен сенің Достыммын',['Басты бет','Сканерлеу','Естеліктер','Чат','Параметрлер','Музыка','Оқу','Күнделік','Ауа райы','Бүгін','Көңіл-күй','Тыңдап тұрмын…','Сөйлеп тұрмын…','Ойланып тұрмын…','Микрофонды басып сөйлеңіз','Қалай көмектесе аламын?','Тіл','Батарея']),
];

AppLang _langByCode(String code) =>
    _langs.firstWhere((l) => l.code == code, orElse: () => _langs.first);

/// زبان بدلتے ہی مرکزی اسکرین بھی بدل جائے۔
final _langNotifier = ValueNotifier<String>('ur');

Future<AppLang> _currentLang() async {
  try {
    final p = await SharedPreferences.getInstance();
    return _langByCode(_prefsString(p, 'app_language', 'ur'));
  } catch (_) {
    return _langs.first;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // کوئی بھی خرابی آئے تو ایپ بند ہونے کے بجائے اردو پیغام دکھائے۔
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
  ErrorWidget.builder = (details) => const MaterialApp(
    debugShowCheckedModeBanner: false,
    home: Scaffold(
      backgroundColor: Color(0xFF050B1E),
      body: Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'معذرت علی، ایپ میں ایک خرابی آ گئی ہے۔\n'
            'ایپ بند کر کے دوبارہ کھولیں۔',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 20, height: 1.8),
          ),
        ),
      ),
    ),
  );
  // ایپ پہلے کھلے گی؛ بیک گراؤنڈ سروس بعد میں لگے گی۔
  // پہلے سروس کا انتظار ہوتا تھا، وہ رک جائے تو اسکرین ہی نہیں آتی تھی۔
  runApp(const DostApp());
  unawaited(_configureBackgroundServiceSafely());
}

/// بیک گراؤنڈ سروس محفوظ طریقے سے لگائیں — خرابی آئے تو ایپ چلتی رہے۔
Future<void> _configureBackgroundServiceSafely() async {
  try {
    await _configureBackgroundService().timeout(const Duration(seconds: 10));
  } catch (_) {
    // سروس نہ لگے تو بھی ایپ عام طریقے سے چلے گی۔
  }
}

Future<void> _configureBackgroundService() async {
  final prefs = await SharedPreferences.getInstance();
  final enabled = _prefsBool(prefs, 'bg_service', false);
  final service = FlutterBackgroundService();
  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: _onBackgroundStart,
      autoStart: enabled,
      isForegroundMode: true,
      notificationChannelId: 'dost_background',
      initialNotificationTitle: 'دوست',
      initialNotificationContent: 'دوست سن رہا ہے',
      foregroundServiceNotificationId: 249,
      foregroundServiceTypes: [AndroidForegroundType.microphone],
    ),
    iosConfiguration: IosConfiguration(autoStart: false),
  );
}

@pragma('vm:entry-point')
void _onBackgroundStart(ServiceInstance service) async {
  try {
    if (service is AndroidServiceInstance) {
      service.setAsForegroundService();
      service.setForegroundNotificationInfo(
        title: 'دوست',
        content: 'دوست سن رہا ہے',
      );
    }
    service.on('stop').listen((_) => service.stopSelf());
    // نوٹیفکیشن تازہ رکھیں تاکہ سروس چلتی رہے۔
    Timer.periodic(const Duration(minutes: 1), (_) {
      try {
        if (service is AndroidServiceInstance) {
          service.setForegroundNotificationInfo(
            title: 'دوست',
            content: 'دوست سن رہا ہے',
          );
        }
      } catch (_) {}
    });
  } catch (_) {
    // سروس میں خرابی آئے تو ایپ پر اثر نہیں پڑے گا۔
  }
}

/// آن لائن آواز کا نتیجہ — ناکامی خاموش نہیں رہے گی، وجہ اسکرین پر نظر آئے گی۔
class OnlineVoiceResult {
  final bool ok;
  final String message;

  /// آواز چل جائے مگر راستہ بدلنا پڑے تو یہ وجہ اسکرین پر نظر آئے گی۔
  final String notice;
  const OnlineVoiceResult(this.ok, this.message, {this.notice = ''});
}

/// پرانی مفت آن لائن آواز (بغیر key) — Gemini نہ چلے تو متبادل۔
/// صرف جواب کا متن آواز بننے کے لیے Google کو جاتا ہے۔
/// تینوں آوازوں کا فرق اس میں بھی رہے: نرم تیز/ہلکی، مردانہ آہستہ/بھاری، عام درمیانی۔
Future<OnlineVoiceResult> _speakTranslateOnline(
  String text,
  AudioPlayer player, {
  String? preset,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final name = preset ?? _prefsString(prefs, 'voice_name', 'نرم آواز');
  final playbackRate = name == 'نرم آواز'
      ? 1.18
      : name == 'مردانہ آواز'
      ? 0.82
      : 1.0;
  try {
    final clean = text.replaceAll(RegExp(r'[#*_`]'), ' ').trim();
    if (clean.isEmpty) {
      return const OnlineVoiceResult(false, 'متن خالی تھا');
    }
    final parts = <String>[];
    var rest = clean;
    while (rest.length > 180) {
      var cut = rest.lastIndexOf('۔', 180);
      if (cut < 60) cut = rest.lastIndexOf(' ', 180);
      if (cut < 60) cut = 180;
      parts.add(rest.substring(0, cut + 1).trim());
      rest = rest.substring(cut + 1).trim();
    }
    if (rest.isNotEmpty) parts.add(rest);
    for (final part in parts) {
      Uint8List? audio;
      String lastError = 'انٹرنیٹ سے جواب نہیں آیا';
      // دو راستے آزمائیں: پہلا نہ چلے تو دوسرا خود آزمایا جائے گا۔
      for (final host in ['translate.google.com', 'translate.googleapis.com']) {
        try {
          final uri = Uri.https(host, '/translate_tts', {
            'ie': 'UTF-8',
            'client': 'tw-ob',
            'q': part,
            'tl': (await _currentLang()).code == 'zh' ? 'zh-CN' : (await _currentLang()).code,
          });
          final res = await http
              .get(
                uri,
                headers: {
                  'User-Agent':
                      'Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 '
                      '(KHTML, like Gecko) Chrome/120.0 Mobile Safari/537.36',
                  'Referer': 'https://translate.google.com/',
                  'Accept': 'audio/mpeg,*/*',
                },
              )
              .timeout(const Duration(seconds: 25));
          if (res.statusCode == 200 && res.bodyBytes.length >= 1000) {
            audio = res.bodyBytes;
            break;
          }
          lastError = 'آن لائن آواز کا جواب ${res.statusCode} آیا';
        } catch (e) {
          lastError = 'انٹرنیٹ سست یا بند لگ رہا ہے';
        }
      }
      if (audio == null) return OnlineVoiceResult(false, lastError);
      await player.stop();
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(1.0);
      final done = player.onPlayerComplete.first;
      await player.play(BytesSource(audio));
      await player.setPlaybackRate(playbackRate);
      await done.timeout(const Duration(seconds: 90));
    }
    return const OnlineVoiceResult(true, 'پرانی آن لائن آواز چل رہی ہے');
  } catch (e) {
    return const OnlineVoiceResult(false, 'آن لائن آواز چل نہیں سکی');
  }
}

/// Gemini آواز کے ماڈل — موجودہ ماڈل پہلے، ہلکا ماڈل متبادل۔
/// پرانے preview TTS ماڈل بند ہو چکے ہیں، اس لیے وہ استعمال نہیں ہوں گے۔
const _geminiTtsModels = [
  'gemini-3.8-flash-tts',
  'gemini-3.8-flash-lite-tts',
  'gemini-3.1-flash-tts-preview',
  'gemini-2.5-flash-preview-tts',
];

/// ہر پسند کے لیے الگ Gemini آواز اور لہجہ، تاکہ تینوں سننے میں الگ لگیں۔
({String voice, String style, double rate}) _geminiVoiceFor(String name, [String langName = 'Pakistani Urdu']) {
  switch (name) {
    case 'مردانہ آواز':
      return (
        voice: 'Orus',
        style:
            'Speak in clear, natural $langName pronunciation with a '
            'warm, confident adult male tone and a calm, slightly slow pace. '
            'If the text is Roman Urdu, pronounce it as Urdu words, not as '
            'English spelling. Read only the supplied text.',
        rate: 0.96,
      );
    case 'عام آواز':
      return (
        voice: 'Kore',
        style:
            'Speak in clear, natural $langName pronunciation with a '
            'friendly, balanced tone and normal pace. If the text is Roman '
            'Urdu, pronounce it as Urdu words, not as English spelling. '
            'Read only the supplied text.',
        rate: 1.0,
      );
    case 'نرم آواز':
    default:
      return (
        voice: 'Aoede',
        style:
            'Speak in clear, natural $langName pronunciation with a '
            'soft, warm, gentle and beautiful tone at a relaxed pace. '
            'Pronounce every word correctly. If the text is Roman Urdu, '
            'pronounce it as Urdu words, not as English spelling. '
            'Read only the supplied text.',
        rate: 1.0,
      );
  }
}

/// لمبے جواب کو جملوں کے حساب سے چھوٹے حصوں میں بانٹیں۔
List<String> _voiceChunks(String text, int maxLength) {
  final clean = text.replaceAll(RegExp(r'[#*_`]'), ' ').trim();
  if (clean.isEmpty) return const [];
  final chunks = <String>[];
  var rest = clean;
  while (rest.length > maxLength) {
    var cut = -1;
    for (final mark in ['۔', '؟', '!', '.', '\n']) {
      final at = rest.lastIndexOf(mark, maxLength);
      if (at > cut) cut = at;
    }
    if (cut < maxLength ~/ 3) cut = rest.lastIndexOf(' ', maxLength);
    if (cut < maxLength ~/ 3) cut = maxLength - 1;
    chunks.add(rest.substring(0, cut + 1).trim());
    rest = rest.substring(cut + 1).trim();
  }
  if (rest.isNotEmpty) chunks.add(rest);
  return chunks.where((e) => e.isNotEmpty).toList();
}

/// Gemini کبھی WAV اور کبھی خام PCM بھیجتا ہے؛ PCM ہو تو WAV سرنامہ لگائیں۔
Uint8List _playableGeminiAudio(Uint8List bytes, String mimeType) {
  final isWav =
      bytes.length >= 4 &&
      bytes[0] == 0x52 && // R
      bytes[1] == 0x49 && // I
      bytes[2] == 0x46 && // F
      bytes[3] == 0x46; // F
  if (isWav) return bytes;

  final lowerMime = mimeType.toLowerCase();
  final looksPcm =
      lowerMime.contains('l16') ||
      lowerMime.contains('pcm') ||
      lowerMime.contains('audio/wav') ||
      lowerMime.contains('audio/x-wav');
  if (!looksPcm) return bytes;

  var sampleRate = 24000;
  final rateMatch = RegExp(r'rate=(\d+)').firstMatch(lowerMime);
  if (rateMatch != null) {
    sampleRate = int.tryParse(rateMatch.group(1)!) ?? sampleRate;
  }
  const channels = 1;
  const bitsPerSample = 16;
  final byteRate = sampleRate * channels * bitsPerSample ~/ 8;
  const blockAlign = channels * bitsPerSample ~/ 8;
  final header = ByteData(44);
  void writeAscii(int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      header.setUint8(offset + i, value.codeUnitAt(i));
    }
  }

  writeAscii(0, 'RIFF');
  header.setUint32(4, 36 + bytes.length, Endian.little);
  writeAscii(8, 'WAVE');
  writeAscii(12, 'fmt ');
  header.setUint32(16, 16, Endian.little);
  header.setUint16(20, 1, Endian.little); // PCM
  header.setUint16(22, channels, Endian.little);
  header.setUint32(24, sampleRate, Endian.little);
  header.setUint32(28, byteRate, Endian.little);
  header.setUint16(32, blockAlign, Endian.little);
  header.setUint16(34, bitsPerSample, Endian.little);
  writeAscii(36, 'data');
  header.setUint32(40, bytes.length, Endian.little);
  return Uint8List.fromList([...header.buffer.asUint8List(), ...bytes]);
}

String _geminiVoiceError(int statusCode, String body) {
  final lower = body.toLowerCase();
  if (statusCode == 400 || statusCode == 401 || statusCode == 403) {
    if (lower.contains('api key') ||
        lower.contains('api_key') ||
        lower.contains('permission') ||
        lower.contains('unauthenticated')) {
      return 'Gemini key یا اس کی اجازت درست نہیں لگ رہی';
    }
    return 'Gemini آواز کی درخواست قبول نہیں ہوئی ($statusCode)';
  }
  if (statusCode == 404) return 'Gemini آواز کا ماڈل نہیں ملا';
  if (statusCode == 429) return 'Gemini آواز کی مفت حد پوری ہو گئی ہے';
  if (statusCode >= 500) {
    return 'Google کی طرف سے آواز کا مسئلہ ہے ($statusCode)';
  }
  return 'Gemini آواز نہیں آئی ($statusCode)';
}

/// علی کی اپنی Gemini key سے خوبصورت آواز۔
/// key صرف فون سے سیدھی Google کو جاتی ہے؛ نہ لاگ ہوتی ہے نہ کہیں محفوظ۔
Future<OnlineVoiceResult> _speakGeminiOnline(
  String text,
  AudioPlayer player,
  String key, {
  String? preset,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final name = preset ?? _prefsString(prefs, 'voice_name', 'نرم آواز');
  final choice = _geminiVoiceFor(name, (await _currentLang()).english);
  final chunks = _voiceChunks(text, 1500);
  if (chunks.isEmpty) {
    return const OnlineVoiceResult(false, 'متن خالی تھا');
  }

  for (final chunk in chunks) {
    Uint8List? audio;
    var lastError = 'Gemini آواز نہیں آئی';

    for (final model in _geminiTtsModels) {
      try {
        final res = await http
            .post(
              Uri.parse(
                'https://generativelanguage.googleapis.com/v1beta/'
                'models/$model:generateContent',
              ),
              headers: {
                'Content-Type': 'application/json',
                'x-goog-api-key': key.trim(),
              },
              body: jsonEncode({
                'contents': [
                  {
                    'role': 'user',
                    'parts': [
                      {
                        'text': chunk,
                        'speechMetadata': {'style': choice.style},
                      },
                    ],
                  },
                ],
                'generationConfig': {
                  'responseModalities': ['AUDIO'],
                  'speechConfig': {
                    'voiceConfig': {
                      'prebuiltVoiceConfig': {'voiceName': choice.voice},
                    },
                  },
                },
              }),
            )
            .timeout(const Duration(seconds: 60));

        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          final candidates = data['candidates'] as List?;
          final parts = candidates != null && candidates.isNotEmpty
              ? (candidates.first as Map?)?['content']?['parts'] as List?
              : null;
          for (final part in parts ?? const []) {
            if (part is! Map) continue;
            final inline = part['inlineData'];
            if (inline is! Map) continue;
            final encoded = inline['data'];
            if (encoded is! String || encoded.isEmpty) continue;
            final decoded = base64Decode(encoded);
            if (decoded.length < 1000) continue;
            audio = _playableGeminiAudio(
              decoded,
              '${inline['mimeType'] ?? ''}',
            );
            break;
          }
          if (audio != null) break;
          lastError = 'Gemini سے آواز خالی آئی';
          continue;
        }

        lastError = _geminiVoiceError(res.statusCode, res.body);
        // key یا اجازت کا مسئلہ دوسرے ماڈل سے بھی حل نہیں ہوگا۔
        if (res.statusCode == 400 ||
            res.statusCode == 401 ||
            res.statusCode == 403) {
          return OnlineVoiceResult(false, lastError);
        }
        // مفت حد ہر ماڈل کی الگ ہوتی ہے (روزانہ تقریباً 10 بار)،
        // اس لیے 429 پر اگلا ماڈل آزمائیں۔ 404/عارضی خرابی پر بھی یہی۔
      } on TimeoutException {
        return const OnlineVoiceResult(
          false,
          'انٹرنیٹ بہت سست ہے، Gemini آواز وقت پر نہیں آئی',
        );
      } catch (_) {
        return const OnlineVoiceResult(
          false,
          'انٹرنیٹ نہیں چل رہا لگتا ہے، Gemini آواز نہیں آئی',
        );
      }
    }

    if (audio == null) return OnlineVoiceResult(false, lastError);
    try {
      await player.stop();
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(1.0);
      final done = player.onPlayerComplete.first;
      await player.play(BytesSource(audio));
      await player.setPlaybackRate(choice.rate);
      await done.timeout(const Duration(seconds: 120));
    } catch (_) {
      return const OnlineVoiceResult(
        false,
        'Gemini آواز آ گئی مگر فون پر چل نہیں سکی',
      );
    }
  }
  return const OnlineVoiceResult(true, 'Gemini خوبصورت آواز چل رہی ہے');
}

/// Microsoft Edge کی مفت پاکستانی اردو آواز (عظمیٰ/اسد) — key نہیں چاہیے۔
/// صرف جواب کا متن آواز بننے کے لیے Microsoft کو جاتا ہے۔
/// یہ سرکاری API نہیں، Edge کے Read Aloud والا راستہ ہے؛ بند ہو جائے تو
/// ایپ خود Gemini/پرانی آواز پر چلی جائے گی اور وجہ اسکرین پر آئے گی۔
// Sec-MS-GEC v2 token (Microsoft Edge Read Aloud) — ported algorithm.
const _edgeMask = 0xFFFFFFFF;
const _edgeTrustedToken = '6A5AA1D4EAFF4E9FB37E23D68491D6F4';

const _edgeShaInitial = [
  0x6A09E667,
  0xBB67AE85,
  0x3C6EF372,
  0xA54FF53A,
  0x510E527F,
  0x9B05688C,
  0x1F83D9AB,
  0x5BE0CD19,
];
const _edgeShaState = [
  0xFD9FBEA2,
  0x91243CE7,
  0xBE499094,
  0xCD2E1E0A,
  0x6C006F49,
  0x04BD35AB,
  0xFEB0A7E4,
  0x03EFFBD2,
];
const _edgeShaSchedule = [
  0xEB24BF9E,
  0x1558691F,
  0xA0C09EE2,
  0x0CFA32BA,
  0xA622EE8C,
  0xD1DD9491,
  0xC0DD25A0,
  0xF9E70AB6,
  0xF0C31573,
  0x7058CE4E,
  0x7188E606,
  0x00E5AB33,
  0xD258B060,
  0x72766564,
];
const _edgeShaK = [
  0x428A2F98,
  0x71374491,
  0xB5C0FBCF,
  0xE9B5DBA5,
  0x3956C25B,
  0x59F111F1,
  0x923F82A4,
  0xAB1C5ED5,
  0xD807AA98,
  0x12835B01,
  0x243185BE,
  0x550C7DC3,
  0x72BE5D74,
  0x80DEB1FE,
  0x9BDC06A7,
  0xC19BF174,
  0xE49B69C1,
  0xEFBE4786,
  0x0FC19DC6,
  0x240CA1CC,
  0x2DE92C6F,
  0x4A7484AA,
  0x5CB0A9DC,
  0x76F988DA,
  0x983E5152,
  0xA831C66D,
  0xB00327C8,
  0xBF597FC7,
  0xC6E00BF3,
  0xD5A79147,
  0x06CA6351,
  0x14292967,
  0x27B70A85,
  0x2E1B2138,
  0x4D2C6DFC,
  0x53380D13,
  0x650A7354,
  0x766A0ABB,
  0x81C2C92E,
  0x92722C85,
  0xA2BFE8A1,
  0xA81A664B,
  0xC24B8B70,
  0xC76C51A3,
  0xD192E819,
  0xD6990624,
  0xF40E3585,
  0x106AA070,
  0x19A4C116,
  0x1E376C08,
  0x2748774C,
  0x34B0BCB5,
  0x391C0CB3,
  0x4ED8AA4A,
  0x5B9CCA4F,
  0x682E6FF3,
  0x748F82EE,
  0x78A5636F,
  0x84C87814,
  0x8CC70208,
  0x90BEFFFA,
  0xA4506CEB,
  0xBEF9A3F7,
  0xC67178F2,
];
const _edgeShaAdjustment = 0xC9DC06A7;
final _edgeShaBlockK = [
  ..._edgeShaK.sublist(0, 14),
  _edgeShaAdjustment,
  ..._edgeShaK.sublist(15),
];
const _edgeSigma0Adjustment = 0x059C0B80;
const _edgeSigma1Adjustment = 0x000B92C0;

const _edgeCs64Coefficients = [
  (0xE82E91B1, 0xB32700D0),
  (0x44DE24C6, 0x88DFF51D),
  (0x3BEB65BC, 0x29514038),
  (0xC89C5933, 0xB328CBDF),
  (0x8D1EC211, 0xD405B4D5),
  (0x314EF5D5, 0x26E55F3C),
  (0xE92491B1, 0x607801C6),
  (0xF0A5B9D5, 0x82B2C1FB),
  (0x06064CF3, 0xFA51A3DA),
  (0xDA79FA60, 0x207CC464),
  (0xBED20560, 0x3C3C74F3),
  (0x89F9C9F8, 0xD2D14B61),
  (0x35FA38C6, 0xBB04A2C1),
  (0xCB49E3C6, 0xC5626167),
];
const _edgeCs64Factor = 0x82893933;
const _edgeCs64Adjustment0 = 0xF2F90B1A;
const _edgeCs64Adjustment1 = 0x0B1A0000;

int _edgeRol16(int v) {
  v &= _edgeMask;
  return ((v << 16) | (v >> 16)) & _edgeMask;
}

int _edgeRotr(int v, int n) => ((v >> n) | (v << (32 - n))) & _edgeMask;

int _edgeSigma0(int v) =>
    (_edgeRotr(v, 7) ^ _edgeRotr(v, 18) ^ (v >> 3)) & _edgeMask;
int _edgeSigma1(int v) =>
    (_edgeRotr(v, 17) ^ _edgeRotr(v, 19) ^ (v >> 10)) & _edgeMask;

List<int> _edgeShaRounds(List<int> state, List<int> words, [int first = 0]) {
  var a = state[0], b = state[1], c = state[2], d = state[3];
  var e = state[4], f = state[5], g = state[6], h = state[7];
  final k = first == 14 ? _edgeShaBlockK : _edgeShaK;
  for (var i = first; i < 64; i++) {
    final s1 = _edgeRotr(e, 6) ^ _edgeRotr(e, 11) ^ _edgeRotr(e, 25);
    final ch = (e & f) ^ ((~e & _edgeMask) & g);
    final t1 = (h + s1 + ch + k[i] + words[i]) & _edgeMask;
    final s0 = _edgeRotr(a, 2) ^ _edgeRotr(a, 13) ^ _edgeRotr(a, 22);
    final maj = (a & b) | (c & (a | b));
    final t2 = (s0 + maj) & _edgeMask;
    h = g;
    g = f;
    f = e;
    e = (d + t1) & _edgeMask;
    d = c;
    c = b;
    b = a;
    a = (t1 + t2) & _edgeMask;
  }
  return [a, b, c, d, e, f, g, h];
}

void _edgeExpandSchedule(List<int> words, [int first = 16]) {
  for (var i = first; i < 64; i++) {
    words.add(
      (_edgeSigma1(words[i - 2]) +
              words[i - 7] +
              _edgeSigma0(words[i - 15]) +
              words[i - 16]) &
          _edgeMask,
    );
  }
}

List<int> _edgeShaInit(List<int> data) {
  final words = List<int>.filled(14, 0, growable: true);
  words.add((data[0] << 16) | (data[1] << 8) | data[2]);
  words.add((data[3] << 24) | (data[4] << 16) | (data[5] << 8) | data[6]);
  for (var i = 16; i < 30; i++) {
    var value = _edgeShaSchedule[i - 16];
    if (i - 2 >= 14) {
      value += i == 16
          ? (_edgeSigma1(words[i - 2]) ^ _edgeSigma1Adjustment)
          : _edgeSigma1(words[i - 2]);
    }
    if (i - 7 >= 14) value += words[i - 7];
    if (i - 15 >= 14) {
      value += i == 29
          ? (_edgeSigma0(words[i - 15]) ^ _edgeSigma0Adjustment)
          : _edgeSigma0(words[i - 15]);
    }
    words.add(value & _edgeMask);
  }
  words.add(
    (_edgeSigma1(words[28]) +
            words[23] +
            _edgeSigma0(words[15]) +
            words[14] +
            _edgeShaAdjustment -
            _edgeShaK[14]) &
        _edgeMask,
  );
  _edgeExpandSchedule(words, 31);
  final working = _edgeShaRounds(_edgeShaState, words, 14);
  return [
    for (var i = 0; i < 8; i++) (_edgeShaInitial[i] + working[i]) & _edgeMask,
  ];
}

List<int> _edgeShaDigest(List<int> data) {
  final length = 57 + data.length;
  final padded = <int>[...data.sublist(7), 0x80];
  while ((padded.length + 8) % 64 != 0) {
    padded.add(0);
  }
  final bitLength = length * 8;
  for (var i = 7; i >= 0; i--) {
    padded.add((bitLength >> (8 * i)) & 0xFF);
  }
  var state = _edgeShaInit(data.sublist(0, 7));
  for (var offset = 0; offset < padded.length; offset += 64) {
    final words = <int>[
      for (var i = 0; i < 16; i++)
        (padded[offset + i * 4] << 24) |
            (padded[offset + i * 4 + 1] << 16) |
            (padded[offset + i * 4 + 2] << 8) |
            padded[offset + i * 4 + 3],
    ];
    _edgeExpandSchedule(words);
    final working = _edgeShaRounds(state, words);
    state = [for (var i = 0; i < 8; i++) (state[i] + working[i]) & _edgeMask];
  }
  return [
    for (final w in state) ...[
      (w >> 24) & 0xFF,
      (w >> 16) & 0xFF,
      (w >> 8) & 0xFF,
      w & 0xFF,
    ],
  ];
}

(int, int) _edgeCs64Digest(List<int> data, List<int> digest) {
  int le32(List<int> b, int o) =>
      b[o] | (b[o + 1] << 8) | (b[o + 2] << 16) | (b[o + 3] << 24);
  final keyA = le32(digest, 0) | 1;
  final keyB = le32(digest, 4) | 1;
  final factors = [
    (keyA * _edgeCs64Factor) & _edgeMask,
    (keyB * _edgeCs64Factor) & _edgeMask,
  ];
  final terms = <int>[
    for (var i = 0; i < _edgeCs64Coefficients.length; i++)
      (_edgeCs64Coefficients[i].$1 * factors[i % 2]) & _edgeMask,
  ];
  final offsets = <int>[for (final c in _edgeCs64Coefficients) c.$2];
  final raw = <int>[0, ...data];
  while (raw.length % 4 != 0) {
    raw.add(0);
  }
  final words = <int>[for (var i = 0; i < raw.length; i += 4) le32(raw, i)];
  if (words.length % 2 == 1) words.add(0);
  for (var i = 0; i < words.length; i++) {
    final word = words[i];
    var term = word * (i % 2 == 0 ? keyA : keyB);
    var offset = _edgeRol16(word) * (i % 2 == 0 ? 0xEF0569FB : 0xC31713DB);
    if (i == 0) {
      term += _edgeCs64Adjustment0 * factors[0];
      offset += _edgeCs64Adjustment1;
    }
    terms.add(term & _edgeMask);
    offsets.add(offset & _edgeMask);
  }
  var swapAcc = 0, swapLast = 0, state = 0, acc = 0;
  for (var i = 0; i < terms.length; i += 2) {
    final x = terms[i], y = terms[i + 1];
    var t = _edgeRol16((offsets[i] + x) & _edgeMask);
    var q = (t * 0x76F50F34) & _edgeMask;
    swapAcc += (_edgeRol16(q) * 0xC3EFEA97 + q) & _edgeMask;
    t = _edgeRol16((offsets[i + 1] + y) & _edgeMask);
    q = (t * 0x1881CE3C) & _edgeMask;
    swapLast = (_edgeRol16(q) * 0x35BD1EC9 + q) & _edgeMask;
    swapAcc = (swapAcc + swapLast) & _edgeMask;

    state = (state * keyA + x) & _edgeMask;
    state = (_edgeRol16(state) * 0xCF98B111) & _edgeMask;
    state = (_edgeRol16(state) * 0x87085B9F) & _edgeMask;
    state = (_edgeRol16(state) * 0x12CEB96D) & _edgeMask;
    state = (_edgeRol16(state) * 0x257E1D83) & _edgeMask;
    acc += state;
    t = (state * keyB + y) & _edgeMask;
    t = (_edgeRol16(t) * 0xA27416F5) & _edgeMask;
    t = (_edgeRol16(t) * 0xD38396FF) & _edgeMask;
    state =
        (_edgeRol16((_edgeRol16(t) * 0x7C932B89) & _edgeMask) * 0xBFA49F69) &
        _edgeMask;
    acc = (acc + state) & _edgeMask;
  }
  return (swapLast ^ state, swapAcc ^ acc);
}

String _edgeHex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join().toUpperCase();

String _edgeGecToken([int? unixSeconds]) {
  var ticks =
      (unixSeconds ?? DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000) +
      11644473600;
  ticks -= ticks % 300;
  final str = '${ticks * 10000000}$_edgeTrustedToken';
  final data = str.codeUnits;
  final digest = _edgeShaDigest(data);
  final (a, b) = _edgeCs64Digest(data, digest);
  final cs64 = _edgeHex([
    a & 0xFF,
    (a >> 8) & 0xFF,
    (a >> 16) & 0xFF,
    (a >> 24) & 0xFF,
    b & 0xFF,
    (b >> 8) & 0xFF,
    (b >> 16) & 0xFF,
    (b >> 24) & 0xFF,
  ]);
  return '$cs64-${_edgeHex(digest)}';
}

String _edgeXmlEscape(String t) => t
    .replaceAll('&', '&amp;')
    .replaceAll('<', '&lt;')
    .replaceAll('>', '&gt;')
    .replaceAll('"', '&quot;')
    .replaceAll("'", '&apos;');

String _edgeTimestamp() {
  final n = DateTime.now().toUtc();
  const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  String two(int v) => v.toString().padLeft(2, '0');
  return '${days[n.weekday - 1]} ${months[n.month - 1]} ${two(n.day)} '
      '${n.year} ${two(n.hour)}:${two(n.minute)}:${two(n.second)} '
      'GMT+0000 (Coordinated Universal Time)';
}

String _edgeUuid() {
  final r = math.Random.secure();
  return List.generate(32, (_) => r.nextInt(16).toRadixString(16)).join();
}

/// ایک حصے کی آواز Edge سے لائیں؛ ناکامی پر وجہ کے ساتھ null۔
Future<(Uint8List?, String)> _edgeFetchAudio(
  String part,
  String voice,
  String pitch,
  String rate, [
  String locale = 'ur-PK']) async {
  io.WebSocket? ws;
  try {
    final url =
        'wss://speech.platform.bing.com/consumer/speech/synthesize/'
        'readaloud/edge/v1?TrustedClientToken=$_edgeTrustedToken'
        '&ConnectionId=${_edgeUuid()}'
        '&Sec-MS-GEC=${_edgeGecToken()}'
        '&Sec-MS-GEC-Version=2-143.0.3650.75';
    ws = await io.WebSocket.connect(
      url,
      headers: {
        'User-Agent':
            'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 '
            '(KHTML, like Gecko) Chrome/143.0.0.0 Safari/537.36 '
            'Edg/143.0.0.0',
        'Origin': 'chrome-extension://jdiccldimpdaibmpdkjnbmckianbfold',
        'Pragma': 'no-cache',
        'Cache-Control': 'no-cache',
        'Accept-Language': 'en-US,en;q=0.9',
        'Accept-Encoding': 'gzip, deflate, br, zstd',
        'Cookie': 'muid=${_edgeUuid().toUpperCase()};',
      },
      compression: io.CompressionOptions.compressionDefault,
    ).timeout(const Duration(seconds: 25));
    final ts = _edgeTimestamp();
    ws.add(
      'X-Timestamp:$ts\r\n'
      'Content-Type:application/json; charset=utf-8\r\n'
      'Path:speech.config\r\n\r\n'
      '{"context":{"synthesis":{"audio":{"metadataoptions":'
      '{"sentenceBoundaryEnabled":"false","wordBoundaryEnabled":"true"},'
      '"outputFormat":"audio-24khz-48kbitrate-mono-mp3"}}}}',
    );
    final ssml =
        "<speak version='1.0' "
        "xmlns='http://www.w3.org/2001/10/synthesis' xml:lang='$locale'>"
        "<voice name='$voice'>"
        "<prosody pitch='$pitch' rate='$rate' volume='+0%'>"
        '${_edgeXmlEscape(part)}'
        '</prosody></voice></speak>';
    ws.add(
      'X-RequestId:${_edgeUuid()}\r\n'
      'Content-Type:application/ssml+xml\r\n'
      'X-Timestamp:${ts}Z\r\n'
      'Path:ssml\r\n\r\n$ssml',
    );
    final audio = BytesBuilder();
    await for (final msg in ws.timeout(const Duration(seconds: 45))) {
      if (msg is List<int>) {
        if (msg.length < 2) continue;
        final headerLength = (msg[0] << 8) | msg[1];
        if (msg.length < 2 + headerLength) continue;
        final header = utf8.decode(
          msg.sublist(2, 2 + headerLength),
          allowMalformed: true,
        );
        if (header.contains('Path:audio')) {
          audio.add(msg.sublist(2 + headerLength));
        }
      } else if (msg is String && msg.contains('Path:turn.end')) {
        break;
      }
    }
    final bytes = audio.toBytes();
    if (bytes.length < 1000) {
      return (null, 'Microsoft آواز خالی آئی');
    }
    return (bytes, '');
  } on TimeoutException {
    return (null, 'انٹرنیٹ سست ہے، Microsoft آواز وقت پر نہیں آئی');
  } on io.WebSocketException catch (e) {
    // اصل وجہ اسکرین پر نظر آئے، خاموش فال بیک نہ ہو۔
    return (null, 'Microsoft آواز سے رابطہ نہیں ہوا (${e.message})');
  } on io.SocketException {
    return (null, 'انٹرنیٹ رابطہ نہیں ہوا، Microsoft آواز نہیں آئی');
  } catch (e) {
    return (null, 'Microsoft آواز سے رابطہ نہیں ہوا ($e)');
  } finally {
    try {
      await ws?.close();
    } catch (_) {}
  }
}

Future<OnlineVoiceResult> _speakEdgeOnline(
  String text,
  AudioPlayer player, {
  String? preset,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final name = preset ?? _prefsString(prefs, 'voice_name', 'نرم آواز');
  final lang = await _currentLang();
  // نرم = زنانہ ہلکی، مردانہ = مردانہ آواز، عام = زنانہ عام لہجہ۔
  // ہر زبان کی اپنی Microsoft neural آواز استعمال ہوگی۔
  final (voice, pitch, rate) = switch (name) {
    'مردانہ آواز' => (lang.male, '-5Hz', '-5%'),
    'عام آواز' => (lang.female, '+0Hz', '+0%'),
    _ => (lang.female, '+8Hz', '-3%'),
  };
  final chunks = _voiceChunks(text, 700);
  if (chunks.isEmpty) {
    return const OnlineVoiceResult(false, 'متن خالی تھا');
  }
  for (final chunk in chunks) {
    var (audio, error) =
        await _edgeFetchAudio(chunk, voice, pitch, rate, lang.tts);
    if (audio == null) {
      // ایک بار دوبارہ کوشش: سست انٹرنیٹ پر پہلا رابطہ اکثر ٹوٹ جاتا ہے۔
      await Future.delayed(const Duration(seconds: 1));
      (audio, error) =
          await _edgeFetchAudio(chunk, voice, pitch, rate, lang.tts);
    }
    if (audio == null) return OnlineVoiceResult(false, error);
    try {
      await player.stop();
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setVolume(1.0);
      final done = player.onPlayerComplete.first;
      await player.play(BytesSource(audio));
      await done.timeout(const Duration(seconds: 120));
    } catch (_) {
      return const OnlineVoiceResult(
        false,
        'Microsoft آواز آ گئی مگر فون پر چل نہیں سکی',
      );
    }
  }
  return OnlineVoiceResult(true, 'Microsoft خوبصورت آواز چل رہی ہے: $voice');
}

/// اطلاع دن میں ایک بار ہی دکھائیں، بار بار چیٹ میں نہ آئے۔
Future<String> _onceDailyNotice(
  SharedPreferences prefs,
  String key,
  String notice,
) async {
  final today = DateTime.now().toIso8601String().substring(0, 10);
  if (_prefsString(prefs, key, '') == today) return '';
  await prefs.setString(key, today);
  return notice;
}

/// آواز کا اصل راستہ: پہلے Microsoft کی مفت اردو آواز، پھر Gemini،
/// پھر پرانی آن لائن آواز۔
/// راستہ بدلے تو وجہ خاموش نہیں رہے گی۔
Future<OnlineVoiceResult> _speakOnline(
  String text,
  AudioPlayer player, {
  String? preset,
  bool forTest = false,
}) async {
  final prefs = await SharedPreferences.getInstance();
  final key = _prefsString(prefs, 'gemini_key', '').trim();

  // 1) Microsoft کی مفت پاکستانی اردو آواز — key نہیں چاہیے، تلفظ درست۔
  final edge = await _speakEdgeOnline(text, player, preset: preset);
  if (edge.ok) return edge;

  // 2) Gemini آواز (key ہو تو) — مفت حد روزانہ بہت کم ہے، اس لیے متبادل۔
  var geminiError = '';
  if (key.isNotEmpty) {
    final gemini = await _speakGeminiOnline(text, player, key, preset: preset);
    if (gemini.ok) {
      final notice = forTest
          ? '⚠️ Microsoft آواز نہیں آئی (${edge.message})، '
                'اس لیے Gemini آواز چل رہی ہے۔'
          : await _onceDailyNotice(
              prefs,
              'edge_notice_date',
              '⚠️ آج Microsoft آواز نہیں آئی، اس لیے Gemini آواز چل رہی ہے۔ '
                  'یہ اطلاع دن میں ایک بار آئے گی۔',
            );
      return OnlineVoiceResult(true, gemini.message, notice: notice);
    }
    geminiError = gemini.message;
  }

  // 3) پرانی آن لائن آواز۔
  final old = await _speakTranslateOnline(text, player, preset: preset);
  if (old.ok) {
    final why = geminiError.isNotEmpty
        ? 'Microsoft: ${edge.message}؛ Gemini: $geminiError'
        : edge.message;
    final notice = forTest
        ? '⚠️ خوبصورت آواز نہیں آئی ($why)، اس لیے پرانی آن لائن آواز چل رہی ہے۔'
        : await _onceDailyNotice(
            prefs,
            'edge_notice_date',
            '⚠️ آج خوبصورت آواز نہیں آئی، اس لیے پرانی آن لائن آواز چل رہی ہے۔ '
                'یہ اطلاع دن میں ایک بار آئے گی۔',
          );
    return OnlineVoiceResult(true, old.message, notice: notice);
  }
  return OnlineVoiceResult(
    false,
    'Microsoft: ${edge.message}'
    '${geminiError.isEmpty ? '' : '؛ Gemini: $geminiError'}'
    '؛ پرانی آواز: ${old.message}',
  );
}

const _bg = Color(0xFF050B1E);
const _green = Color(0xFF0A1633);
const _green2 = Color(0xFF3B82F6);
const _gold = Color(0xFFF2C14E);
const _card = Color(0xFF101B38);
const _purple = Color(0xFF8B5CF6);

/// آواز کی پسند — نرم آواز پہلے سے طے ہے تاکہ آواز بھاری نہ لگے۔
const _voicePresets = <String, List<double>>{
  'نرم آواز': [1.35, 0.42],
  'مردانہ آواز': [0.7, 0.5],
  'عام آواز': [1.0, 0.47],
};

Future<void> _applyTtsVoice(
  FlutterTts tts, {
  String? preset,
  double? pitch,
  double? rate,
}) async {
  final p = await SharedPreferences.getInstance();
  // پرانی بھاری آواز والی سیٹنگ ایک بار نرم آواز سے بدل دیں۔
  if (!_prefsBool(p, 'voice_v331', false)) {
    await p.setBool('voice_v331', true);
    await p.setString('voice_name', 'نرم آواز');
    await p.setDouble('voice_pitch', 1.35);
    await p.setDouble('voice_rate', 0.42);
  }
  final name = preset ?? _prefsString(p, 'voice_name', 'نرم آواز');
  final values = _voicePresets[name] ?? _voicePresets['نرم آواز']!;
  final lang = await _currentLang();
  try {
    await tts.setLanguage(lang.tts);
    await tts.setVolume(1.0);
    // فون میں اردو آواز موجود ہو تو پسند کے مطابق چننے کی کوشش کریں۔
    try {
      final voices = await tts.getVoices;
      if (voices is List) {
        final urduVoices = voices.where((v) {
          if (v is! Map) return false;
          final locale = '${v['locale'] ?? ''}'.toLowerCase();
          return locale.startsWith(lang.tts.split('-').first);
        }).toList();
        Map? chosen;
        for (final v in urduVoices) {
          final n = '${(v as Map)['name'] ?? ''}'.toLowerCase();
          final female = n.contains('female') || n.contains('woman');
          final male = n.contains('male') || n.contains('man');
          if (name == 'نرم آواز' && female) chosen = v;
          if (name == 'مردانہ آواز' && male && !female) chosen = v;
          if (chosen != null) break;
        }
        chosen ??= urduVoices.isNotEmpty ? urduVoices.first as Map : null;
        if (chosen != null) {
          await tts.setVoice({
            'name': '${chosen['name']}',
            'locale': '${chosen['locale']}',
          });
        }
      }
    } catch (_) {
      // آواز نہ ملے تو فون کی عام اردو آواز ہی چلے گی۔
    }
    // اونچائی اور رفتار آواز چننے کے بعد لگائیں، ورنہ فون انہیں واپس عام کر دیتا ہے۔
    await tts.setPitch(pitch ?? values[0]);
    await tts.setSpeechRate(rate ?? values[1]);
  } catch (_) {
    // آواز کی سیٹنگ نہ لگے تو بھی ایپ چلتی رہے گی۔
  }
}

class DostApp extends StatelessWidget {
  const DostApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'دوست',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        fontFamily: 'UrduFont',
        colorScheme: ColorScheme.fromSeed(
          seedColor: _green2,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: _bg,
      ),
      home: const SplashPage(),
    );
  }
}

class Msg {
  final String text;
  final bool mine;
  Msg(this.text, this.mine);
}

/// Splash — gehra neela, gol chamakta daira, loading bar.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..forward();
    _go();
  }

  Future<void> _go() async {
    var onboarded = false;
    try {
      final prefs = await SharedPreferences.getInstance();
      onboarded = _prefsBool(prefs, 'onboarded_v32', false);
    } catch (_) {
      onboarded = true; // خرابی ہو تو سیدھا مرکزی اسکرین کھولیں۔
    }
    await Future.delayed(const Duration(milliseconds: 2300));
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => onboarded
            ? const Directionality(
                textDirection: TextDirection.rtl,
                child: HomePage(),
              )
            : const PermissionsPage(),
      ),
    );
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedBuilder(
              animation: _anim,
              builder: (_, child) => Transform.scale(
                scale: 0.9 + _anim.value * 0.15,
                child: child,
              ),
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [_green2, _purple],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _purple.withOpacity(0.65),
                      blurRadius: 45,
                      spreadRadius: 6,
                    ),
                  ],
                ),
                child: const Icon(Icons.mic, size: 72, color: Colors.white),
              ),
            ),
            const SizedBox(height: 34),
            const Text(
              'Dost',
              style: TextStyle(
                fontSize: 56,
                fontWeight: FontWeight.bold,
                color: Colors.white,
                letterSpacing: 1.5,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Your AI Assistant',
              style: TextStyle(fontSize: 18, color: Colors.white70),
            ),
            const SizedBox(height: 10),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              decoration: BoxDecoration(
                color: _gold,
                borderRadius: BorderRadius.circular(99),
              ),
              child: const Text(
                'نیا ورژن v3.4.1',
                style: TextStyle(
                  color: Colors.black,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 44),
            SizedBox(
              width: 220,
              child: AnimatedBuilder(
                animation: _anim,
                builder: (_, __) => ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: _anim.value,
                    minHeight: 6,
                    backgroundColor: Colors.white12,
                    valueColor: const AlwaysStoppedAnimation<Color>(_purple),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Widget _onboardScaffold({
  required String step,
  required String title,
  required String subtitle,
  required List<Widget> children,
  required VoidCallback onDecline,
  required VoidCallback onAccept,
  String acceptLabel = 'Accept',
}) {
  return Scaffold(
    backgroundColor: _bg,
    body: SafeArea(
      child: Column(
        children: [
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(22, 26, 22, 10),
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [_green2, _purple],
                        ),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        step,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 22),
                ...children,
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(22, 8, 22, 22),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: onDecline,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white70,
                      side: const BorderSide(color: Colors.white30),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: const Text(
                      'Decline',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: onAccept,
                    style: FilledButton.styleFrom(
                      backgroundColor: _purple,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                    child: Text(
                      acceptLabel,
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

Widget _infoCard(
  IconData icon,
  String title,
  String body, {
  bool needed = false,
}) {
  return Container(
    margin: const EdgeInsets.only(bottom: 12),
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: _card,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white10),
    ),
    child: Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 46,
          height: 46,
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [_green2, _purple]),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: Colors.white, size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  if (needed)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: _purple.withOpacity(0.25),
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: const Text(
                        'Zaroori',
                        style: TextStyle(fontSize: 12, color: Colors.white),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 5),
              Text(
                body,
                style: const TextStyle(
                  fontSize: 14.5,
                  color: Colors.white70,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

void _declineDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: _card,
      title: const Text('Theek hai, koi zabardasti nahi'),
      content: const Text(
        'Dost aapki marzi ke baghair kuch nahi karega. '
        'Jab dil kare, app dobara khol kar Accept kar dein — '
        'sirf microphone aur camera ki ijazat asal mein maangi jayegi, '
        'woh bhi jab aap khud woh feature istemal karein.',
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Samajh gaya'),
        ),
      ],
    ),
  );
}

/// Page 1/2 — Permissions ki maloomat (Roman Urdu).
class PermissionsPage extends StatelessWidget {
  const PermissionsPage({super.key});
  @override
  Widget build(BuildContext context) {
    return _onboardScaffold(
      step: 'Page 1 / 2',
      title: 'Permissions Ki Maloomat',
      subtitle:
          'Dost ko kaam karne ke liye kuch ijazaton ki zaroorat hoti hai. '
          'Har ijazat ki wajah neeche saaf likhi hai — sirf jo asal mein '
          'istemal hoti hai wahi maangi jayegi, baqi sirf maloomat ke liye hain.',
      onDecline: () => _declineDialog(context),
      onAccept: () => Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const PrivacyPage()),
      ),
      children: [
        _infoCard(
          Icons.mic,
          'Microphone',
          'Aapki awaaz sunna zaroori hai, warna Dost aapki baat samajh hi nahi sakta. Sirf jab aap mic dabate hain tab sunta hai.',
          needed: true,
        ),
        _infoCard(
          Icons.photo_camera,
          'Camera',
          'Jab aap khud tasveer dikhayein to Dost dekh kar bata sakta hai ke is mein kya hai.',
          needed: true,
        ),
        _infoCard(
          Icons.call,
          'Phone Calls / Call Log',
          'Sirf tab jab aap kahein "call karo" — number aap khud bolte hain. Call log Dost nahi parhta.',
        ),
        _infoCard(
          Icons.contacts,
          'Contacts',
          'Abhi istemal nahi hota. Aindah naam bol kar call karne ke liye optional hoga, aapki marzi se.',
        ),
        _infoCard(
          Icons.location_on,
          'Location',
          'Abhi istemal nahi hoti. Dost aapki location track nahi karta.',
        ),
        _infoCard(
          Icons.notifications,
          'Notifications',
          'Yaad-dahani ke waqt par aapko batane ke liye, sirf agar aap ijazat dein.',
        ),
        _infoCard(
          Icons.calendar_month,
          'Calendar / Alarms / Reminders',
          'Aapki yaad-dahaniyan phone mein hi save hoti hain. Calendar Dost nahi parhta.',
        ),
        _infoCard(
          Icons.settings,
          'System Settings / DND',
          'Abhi istemal nahi hota. Dost aapki phone settings khud nahi badalta.',
        ),
      ],
    );
  }
}

/// Page 2/2 — Data aur privacy.
class PrivacyPage extends StatelessWidget {
  const PrivacyPage({super.key});
  @override
  Widget build(BuildContext context) {
    return _onboardScaffold(
      step: 'Page 2 / 2',
      title: 'Data Aur Privacy',
      subtitle: 'Aapka Data Sirf Aapke Phone Mein',
      onDecline: () => _declineDialog(context),
      onAccept: () => Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => const IdentityPage()),
      ),
      children: [
        _infoCard(
          Icons.phone_android,
          'Sab kuch phone mein',
          'Aapke notes, yaad-dahaniyan, settings aur Gemini key — sab sirf aapke phone ki apni memory mein save hote hain.',
        ),
        _infoCard(
          Icons.cloud_off,
          'Hamara koi server nahi',
          'Dost ka apna koi server nahi hai. Koi data collect nahi hota, koi tracking ya analytics nahi, kuch kahin upload nahi hota.',
        ),
        _infoCard(
          Icons.key,
          'Gemini API ki wazahat',
          'Sirf ek baat saaf rahe: jab aap khud Gemini se sawal poochhein ya tasveer dikhayein, to woh sawal ya tasveer jawab ke liye Google Gemini ko jati hai. '
              'Agar aap key na lagayein to app mukammal offline chalti hai aur data phone se bahar bilkul nahi jata.',
        ),
        _infoCard(
          Icons.lock,
          'Key aapki, sirf aapke paas',
          'Gemini key sirf aapke phone mein rehti hai, app ke code mein kahin nahi likhi. Kisi ko na bhejein.',
        ),
      ],
    );
  }
}

/// Setup Step 1 — Set up your identity.
class IdentityPage extends StatefulWidget {
  const IdentityPage({super.key});
  @override
  State<IdentityPage> createState() => _IdentityPageState();
}

class _IdentityPageState extends State<IdentityPage> {
  final _user = TextEditingController(text: 'Ali');
  final _assistant = TextEditingController(text: 'Dost');

  @override
  void dispose() {
    _user.dispose();
    _assistant.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      'user_name',
      _user.text.trim().isEmpty ? 'Ali' : _user.text.trim(),
    );
    await prefs.setString(
      'assistant_name',
      _assistant.text.trim().isEmpty ? 'Dost' : _assistant.text.trim(),
    );
    await prefs.setBool('onboarded_v32', true);
    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const Directionality(
          textDirection: TextDirection.rtl,
          child: HomePage(),
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController ctrl, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: ctrl,
          onChanged: (_) => setState(() {}),
          style: const TextStyle(fontSize: 17, color: Colors.white),
          decoration: InputDecoration(
            prefixIcon: Icon(icon, color: _purple),
            filled: true,
            fillColor: _card,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Colors.white12),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Colors.white12),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: _purple, width: 2),
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = _user.text.trim().isEmpty ? 'Ali' : _user.text.trim();
    final assistant = _assistant.text.trim().isEmpty
        ? 'Dost'
        : _assistant.text.trim();
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 26, 22, 22),
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [_green2, _purple]),
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: const Text(
                    'Setup · Step 1',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              'Set up your identity',
              style: TextStyle(
                fontSize: 30,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Apna naam aur apne assistant ka naam rakhein. '
              'Yeh naam sirf aapke phone mein save honge.',
              style: TextStyle(
                fontSize: 16,
                color: Colors.white70,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 26),
            _field('Your Name', _user, Icons.person),
            const SizedBox(height: 20),
            _field('Assistant Name', _assistant, Icons.smart_toy),
            const SizedBox(height: 28),
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _green2.withOpacity(0.35),
                    _purple.withOpacity(0.35),
                  ],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                children: [
                  const Icon(Icons.waving_hand, color: _gold, size: 34),
                  const SizedBox(height: 10),
                  Text(
                    'Good morning, $user · Hey $assistant',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 30),
            FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(
                backgroundColor: _purple,
                padding: const EdgeInsets.symmetric(vertical: 17),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Text(
                'Save & continue',
                style: TextStyle(fontSize: 17),
              ),
            ),
          ],
        ),
      ),
    );
  }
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
  final _picker = ImagePicker();
  final _player = AudioPlayer();
  final _msgs = <Msg>[];
  final _history = <Map<String, String>>[]; // Gemini گفتگو کی یاد
  final _scroll = ScrollController();
  bool _ready = false;
  bool _listening = false;
  bool _speaking = false;
  bool _thinking = false;
  String _partial = '';
  String _voiceStatusHome = 'آواز: Microsoft خوبصورت آواز آزمائی جائے گی';
  String _locale = 'ur_PK';
  late final AnimationController _pulse;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);
    _init();
  }

  Future<void> _applyVoice() => _applyTtsVoice(_tts);

  Future<void> _init() async {
    // ہر قدم الگ محفوظ ہے: ایک چیز نہ چلے تو ایپ پھر بھی کھلی رہے گی
    // اور علی کو اسکرین پر اردو میں وجہ نظر آئے گی۔
    try {
      _ready = await _stt
          .initialize(
            onStatus: (st) {
              if (st == 'done' || st == 'notListening') {
                if (mounted) setState(() => _listening = false);
              }
            },
            onError: (_) {
              if (mounted) setState(() => _listening = false);
            },
          )
          .timeout(const Duration(seconds: 10), onTimeout: () => false);
    } catch (_) {
      _ready = false;
    }
    try {
      final lang = await _currentLang();
      _langNotifier.value = lang.code;
      _locale = lang.stt;
      final locales = await _stt.locales();
      if (!locales.any((l) => l.localeId.startsWith(lang.code))) {
        _locale = lang.code == 'ur' ? 'en_US' : lang.stt;
      }
    } catch (_) {}
    _loadDashboard();
    try {
      await _applyVoice();
      _tts.setStartHandler(() {
        if (mounted) setState(() => _speaking = true);
      });
      _tts.setCompletionHandler(() {
        if (mounted) setState(() => _speaking = false);
      });
    } catch (_) {}
    if (mounted) setState(() {});
    var userName = 'Ali';
    var assistantName = 'Dost';
    try {
      final prefs = await SharedPreferences.getInstance();
      userName = _prefsString(prefs, 'user_name', 'Ali');
      assistantName = _prefsString(prefs, 'assistant_name', 'Dost');
      _userName = userName;
      _assistantName = assistantName;
      // v3.4.1: علی کی شکایت پر آن لائن خوبصورت آواز ایک بار خود آن کر دیں،
      // بعد میں سیٹنگز سے بند کرنا علی کے ہاتھ میں رہے گا۔
      if (!_prefsBool(prefs, 'voice_fix_v341', false)) {
        await prefs.setBool('online_voice', true);
        await prefs.setBool('voice_fix_v341', true);
      }
    } catch (_) {}
    try {
      final lang = await _currentLang();
      await _say(lang.code == 'ur'
          ? 'السلام علیکم $userName! میں آپ کا $assistantName ہوں۔ '
              'مائیک دبا کر کچھ بھی بولیں، یا کیمرہ دبا کر تصویر دکھائیں، '
              'میں بتاؤں گا اس میں کیا ہے۔'
          : '${lang.sample}. ${lang.t('howHelp')}');
    } catch (_) {
      if (mounted) {
        _add(
          'السلام علیکم علی! میں آپ کا دوست ہوں۔ '
          'آواز میں خرابی آ گئی ہے، مگر ایپ کھل گئی ہے۔',
          false,
        );
      }
    }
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
        _scroll.animateTo(
          _scroll.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _say(String text) async {
    _add(text, false);
    try {
      await _tts.stop();
    } catch (_) {}
    try {
      await _player.stop();
    } catch (_) {}
    var online = true;
    try {
      final prefs = await SharedPreferences.getInstance();
      online = _prefsBool(prefs, 'online_voice', true);
    } catch (_) {}
    if (online) {
      if (mounted) {
        setState(() {
          _speaking = true;
          _voiceStatusHome = 'آواز: Microsoft خوبصورت آواز لا رہا ہوں…';
        });
      }
      OnlineVoiceResult result;
      try {
        result = await _speakOnline(text, _player);
      } catch (_) {
        result = const OnlineVoiceResult(false, 'آن لائن آواز چل نہیں سکی');
      }
      if (mounted) setState(() => _speaking = false);
      if (result.ok) {
        if (mounted) {
          setState(() => _voiceStatusHome = 'آواز: ${result.message}');
        }
        if (result.notice.isNotEmpty) _add(result.notice, false);
        return;
      }
      if (mounted) {
        setState(
          () => _voiceStatusHome =
              'آواز: آن لائن نہیں آئی، فون والی چل رہی ہے',
        );
      }
      // خاموش فال بیک نہیں: علی کو اسکرین پر صاف بتائیں۔
      _add(
        '⚠️ آن لائن آواز نہیں آئی (${result.message})، '
        'اس لیے فون والی آواز چل رہی ہے۔',
        false,
      );
    }
    if (!online && mounted) {
      setState(
        () => _voiceStatusHome =
            'آواز: آن لائن بند ہے، فون والی چل رہی ہے',
      );
    }
    try {
      await _applyVoice();
      await _tts.speak(text);
    } catch (_) {
      _add('⚠️ آواز چل نہیں سکی، مگر جواب اوپر لکھا ہے۔', false);
    }
  }

  Future<String> _key() async {
    final p = await SharedPreferences.getInstance();
    return _prefsString(p, 'gemini_key', '');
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
        _say(
          'معذرت علی، مائیک کی اجازت نہیں ملی۔ '
          'فون کی سیٹنگز میں اس ایپ کو مائیک کی اجازت دے دیں۔',
        );
        return;
      }
    }
    await _tts.stop();
    await _player.stop();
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
    final t = raw.toLowerCase();

    // کیمرہ / تصویر کی آواز کمانڈ
    if (t.contains('تصویر دیکھو') ||
        t.contains('کیمرہ کھولو') ||
        t.contains('یہ کیا ہے')) {
      await _pickImage(ImageSource.camera);
      return;
    }
    // ویب تلاش
    if (t.contains('تلاش کرو') || t.contains('سرچ کرو')) {
      final q = raw
          .replaceAll(RegExp(r'تلاش کرو|سرچ کرو|کہ|کے بارے میں'), '')
          .trim();
      final query = q.isEmpty ? raw : q;
      await launchUrl(
        Uri.parse(
          'https://www.google.com/search?q=${Uri.encodeComponent(query)}',
        ),
        mode: LaunchMode.externalApplication,
      );
      await _say('جی علی، گوگل پر تلاش کھول دی ہے: $query');
      return;
    }

    final key = await _key();
    final lang = await _currentLang();
    if (lang.code == 'ur' || key.isEmpty) {
      final reply = await Brain.answer(raw);
      if (reply != null) {
        await _say(reply);
        return;
      }
    }
    if (key.isNotEmpty) {
      setState(() => _thinking = true);
      _add('سوچ رہا ہوں…', false);
      final result = await Brain.geminiChat(key, raw, _history);
      final ans = result.text;
      setState(() {
        _thinking = false;
        _msgs.removeLast();
      });
      if (ans != null) {
        _history.add({'role': 'user', 'text': raw});
        _history.add({'role': 'model', 'text': ans});
        if (_history.length > 20) {
          _history.removeRange(0, _history.length - 20);
        }
        await _say(ans);
        return;
      }
      await _say(result.error ?? 'معذرت علی، جواب نہیں آیا۔ دوبارہ کوشش کریں۔');
      return;
    }
    await _say(
      'معذرت علی، یہ بات سمجھ نہیں آئی۔ آپ کہہ سکتے ہیں: '
      'وقت کیا ہے، لطیفہ سناؤ، آیت سناؤ، یوٹیوب کھولو، '
      'نوٹ لکھو، یاد دہانی لگاؤ، یا تصویر دیکھو۔ '
      'ہر سوال کے ذہین جواب کے لیے اوپر سیٹنگز میں اپنی مفت Gemini key ڈال دیں۔',
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    final key = await _key();
    if (key.isEmpty) {
      await _say(
        'علی، تصویر دیکھنے کے لیے مفت Gemini key چاہیے۔ '
        'اوپر سیٹنگز میں جا کر key ڈال دیں، پھر میں تصویر دیکھ کر بتاؤں گا۔',
      );
      return;
    }
    final img = await _picker.pickImage(
      source: source,
      maxWidth: 1024,
      imageQuality: 80,
    );
    if (img == null) return;
    _add('📷 تصویر بھیجی', true);
    setState(() => _thinking = true);
    _add('تصویر دیکھ رہا ہوں…', false);
    final bytes = await img.readAsBytes();
    final mime = img.path.toLowerCase().endsWith('.png')
        ? 'image/png'
        : 'image/jpeg';
    final result = await Brain.geminiVision(key, base64Encode(bytes), mime);
    final ans = result.text;
    setState(() {
      _thinking = false;
      _msgs.removeLast();
    });
    await _say(
      ans ??
          result.error ??
          'معذرت علی، تصویر سمجھ نہیں آئی۔ دوبارہ کوشش کریں۔',
    );
  }

  void _open(Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            Directionality(textDirection: TextDirection.rtl, child: page),
      ),
    );
  }

  // ===== نیا انٹرفیس: ڈیش بورڈ، نیچے نیویگیشن، سائیڈ مینو =====
  int _tab = 0;
  String _userName = 'Ali';
  String _assistantName = 'Dost';
  String _battery = '--';
  String _weather = '—';
  String _weatherCity = '';
  final _chatCtrl = TextEditingController();

  AppLang get _lang => _langByCode(_langNotifier.value);

  String get _greeting {
    final h = DateTime.now().hour;
    if (_lang.code == 'ur') {
      if (h < 12) return 'صبح بخیر،';
      if (h < 17) return 'دوپہر بخیر،';
      if (h < 20) return 'شام بخیر،';
      return 'شب بخیر،';
    }
    if (h < 12) return 'Good morning,';
    if (h < 17) return 'Good afternoon,';
    if (h < 20) return 'Good evening,';
    return 'Good night,';
  }

  Future<void> _loadDashboard() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _userName = _prefsString(prefs, 'user_name', 'Ali');
      _assistantName = _prefsString(prefs, 'assistant_name', 'Dost');
      _weatherCity = _prefsString(prefs, 'weather_city', '');
      _langNotifier.value = _prefsString(prefs, 'app_language', 'ur');
      _locale = _lang.stt;
    } catch (_) {}
    // بیٹری: فون کی اپنی معلومات، کوئی اجازت نہیں چاہیے۔
    for (final path in [
      '/sys/class/power_supply/battery/capacity',
      '/sys/class/power_supply/BAT0/capacity',
    ]) {
      try {
        final v = (await io.File(path).readAsString()).trim();
        if (v.isNotEmpty) {
          _battery = '$v%';
          break;
        }
      } catch (_) {}
    }
    if (mounted) setState(() {});
    if (_weatherCity.isNotEmpty) _fetchWeather(_weatherCity);
  }

  /// موسم: Open-Meteo مفت سروس، key نہیں چاہیے۔
  /// جگہ کی اجازت زبردستی نہیں؛ علی خود شہر کا نام لکھے گا۔
  Future<void> _fetchWeather(String city) async {
    try {
      final geo = await http
          .get(Uri.parse(
              'https://geocoding-api.open-meteo.com/v1/search?name=${Uri.encodeComponent(city)}&count=1'))
          .timeout(const Duration(seconds: 20));
      final results = (jsonDecode(geo.body)['results'] as List?) ?? [];
      if (results.isEmpty) return;
      final lat = results.first['latitude'];
      final lon = results.first['longitude'];
      final res = await http
          .get(Uri.parse(
              'https://api.open-meteo.com/v1/forecast?latitude=$lat&longitude=$lon&current=temperature_2m,weather_code'))
          .timeout(const Duration(seconds: 20));
      final cur = jsonDecode(res.body)['current'] as Map;
      final temp = (cur['temperature_2m'] as num).round();
      final code = (cur['weather_code'] as num).toInt();
      final icon = code == 0
          ? '☀️'
          : code <= 3
              ? '⛅'
              : code <= 48
                  ? '🌫️'
                  : code <= 67
                      ? '🌧️'
                      : code <= 77
                          ? '❄️'
                          : '⛈️';
      if (mounted) setState(() => _weather = '$icon $temp°');
    } catch (_) {
      // موسم نہ آئے تو کارڈ خالی رہے گا، ایپ چلتی رہے گی۔
    }
  }

  Future<void> _chooseCity() async {
    final ctrl = TextEditingController(text: _weatherCity);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('اپنا شہر لکھیں'),
        content: TextField(
          controller: ctrl,
          decoration: const InputDecoration(
            hintText: 'مثلاً Lahore',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('نہیں')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('محفوظ کریں')),
        ],
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      _weatherCity = ctrl.text.trim();
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('weather_city', _weatherCity);
      if (mounted) setState(() => _weather = '…');
      _fetchWeather(_weatherCity);
    }
  }

  Widget _orb() {
    final active = _listening || _speaking || _thinking;
    return AnimatedBuilder(
      animation: _pulse,
      builder: (_, child) {
        final scale = active ? 1 + _pulse.value * 0.06 : 1.0;
        return Transform.scale(scale: scale, child: child);
      },
      child: GestureDetector(
        onTap: _toggleListen,
        child: Container(
          width: 230,
          height: 230,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: RadialGradient(colors: [
              _listening ? const Color(0xFF7F1D2D) : const Color(0xFF12306E),
              _bg,
            ]),
            border: Border.all(
                color: _listening ? Colors.redAccent : _green2, width: 3),
            boxShadow: [
              BoxShadow(
                  color: (_listening ? Colors.red : _green2)
                      .withOpacity(active ? 0.65 : 0.35),
                  blurRadius: active ? 46 : 26,
                  spreadRadius: 2),
            ],
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('AI ASSISTANT',
                  style: TextStyle(
                      fontSize: 11,
                      letterSpacing: 3,
                      color: Colors.white54)),
              const SizedBox(height: 6),
              ShaderMask(
                shaderCallback: (r) => const LinearGradient(
                        colors: [_green2, _purple, Color(0xFFEC4899)])
                    .createShader(r),
                child: Text(_assistantName,
                    style: const TextStyle(
                        fontSize: 46,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(13, (i) {
                  final h = active
                      ? 8.0 + ((i * 7) % 18) * (0.5 + _pulse.value)
                      : 6.0 + (i % 3) * 3;
                  return Container(
                    width: 3,
                    height: h,
                    margin: const EdgeInsets.symmetric(horizontal: 2),
                    decoration: BoxDecoration(
                        color: _green2,
                        borderRadius: BorderRadius.circular(2)),
                  );
                }),
              ),
              const SizedBox(height: 10),
              Text(
                _thinking
                    ? _lang.t('thinking')
                    : _listening
                        ? _lang.t('listening')
                        : _speaking
                            ? _lang.t('speaking')
                            : _lang.t('howHelp'),
                style: const TextStyle(
                    fontSize: 13, letterSpacing: 1, color: Colors.white70),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _quickBtn(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: OutlinedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: 18, color: Colors.white),
          label: Text(label,
              style: const TextStyle(fontSize: 14, color: Colors.white)),
          style: OutlinedButton.styleFrom(
            backgroundColor: _card,
            side: BorderSide(color: _green2.withOpacity(0.5)),
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28)),
          ),
        ),
      ),
    );
  }

  Widget _infoCard(String title, String big, String small,
      {VoidCallback? onTap}) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: _card,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: _green2.withOpacity(0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style:
                        const TextStyle(fontSize: 13, color: Colors.white60)),
                const SizedBox(height: 6),
                Text(big,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.bold)),
                Text(small,
                    style:
                        const TextStyle(fontSize: 12, color: Colors.white60)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _homeTab() {
    final now = DateTime.now();
    const daysEn = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const monthsEn = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_greeting,
                      style: const TextStyle(
                          fontSize: 19, color: Colors.white70)),
                  Text(_userName,
                      style: const TextStyle(
                          fontSize: 38, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Container(
                    margin: const EdgeInsets.only(top: 6),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(
                      color: _gold,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: const Text(
                      'نیا ورژن v3.4.1',
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                      _listening
                          ? '✨ ${_lang.t('listening')}'
                          : '✨ ${_assistantName} · v3.4.1',
                      style: const TextStyle(color: _green2, fontSize: 15)),
                ],
              ),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: _card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: _green2.withOpacity(0.4)),
              ),
              child: Column(
                children: [
                  Text('🔋 $_battery',
                      style: const TextStyle(
                          fontSize: 19, fontWeight: FontWeight.bold)),
                  Text(_lang.t('battery'),
                      style: const TextStyle(
                          fontSize: 12, color: Colors.white60)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Center(child: _orb()),
        const SizedBox(height: 10),
        Text(
          _voiceStatusHome,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 15, color: _gold, height: 1.6),
        ),
        const SizedBox(height: 4),
        if (_partial.isNotEmpty)
          Text(_partial,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 16, color: _gold)),
        if (_msgs.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: Text(_msgs.last.text,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 16, height: 1.7, color: Colors.white)),
          ),
        const SizedBox(height: 10),
        Row(children: [
          _quickBtn(Icons.music_note, _lang.t('music'), () async {
            await launchUrl(Uri.parse('https://music.youtube.com'),
                mode: LaunchMode.externalApplication);
          }),
          _quickBtn(Icons.school, _lang.t('study'),
              () => _handle('آیت سناؤ')),
          _quickBtn(Icons.edit_note, _lang.t('journal'),
              () => _open(const NotesPage())),
        ]),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _infoCard('☁️ ${_lang.t('weather')}', _weather,
                _weatherCity.isEmpty ? 'شہر چنیں' : _weatherCity,
                onTap: _chooseCity),
            _infoCard('📅 ${_lang.t('today')}', '${now.day}',
                '${daysEn[now.weekday - 1]}, ${monthsEn[now.month - 1]}'),
            _infoCard('💙 ${_lang.t('mood')}', _lang.t('settings') == 'سیٹنگز' ? 'مددگار' : 'Assistant',
                _lang.native,
                onTap: () => _open(const SettingsPage())),
          ],
        ),
        const SizedBox(height: 14),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(children: [
            _chip('😄 لطیفہ', () => _handle('لطیفہ سناؤ')),
            _chip('📖 آیت', () => _handle('آیت سناؤ')),
            _chip('🕐 وقت', () => _handle('وقت کیا ہے')),
            _chip('📷 کیمرہ', () => _pickImage(ImageSource.camera)),
            _chip('🖼️ گیلری', () => _pickImage(ImageSource.gallery)),
          ]),
        ),
      ],
    );
  }

  Widget _scanTab() {
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(_lang.t('scan'),
            style:
                const TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Text(
            'تصویر دکھائیں، دوست دیکھ کر بتائے گا اس میں کیا ہے۔ '
            'لکھائی ہو تو پڑھ کر بھی سنائے گا۔',
            style: TextStyle(fontSize: 16, height: 1.8, color: Colors.white70)),
        const SizedBox(height: 24),
        FilledButton.icon(
          onPressed: () => _pickImage(ImageSource.camera),
          icon: const Icon(Icons.photo_camera),
          label: const Text('کیمرہ', style: TextStyle(fontSize: 18)),
          style: FilledButton.styleFrom(
              backgroundColor: _green2,
              padding: const EdgeInsets.symmetric(vertical: 18)),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: () => _pickImage(ImageSource.gallery),
          icon: const Icon(Icons.photo_library),
          label: const Text('گیلری سے تصویر', style: TextStyle(fontSize: 18)),
          style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 18)),
        ),
        if (_msgs.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(_msgs.last.text,
              style: const TextStyle(fontSize: 17, height: 1.8)),
        ],
      ],
    );
  }

  Widget _chatTab() {
    return Column(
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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  constraints: BoxConstraints(
                      maxWidth: MediaQuery.of(context).size.width * 0.82),
                  decoration: BoxDecoration(
                    color: m.mine ? _gold : _card,
                    borderRadius: BorderRadius.circular(18),
                    border: m.mine
                        ? null
                        : Border.all(color: _green2.withOpacity(0.5)),
                  ),
                  child: Text(m.text,
                      style: TextStyle(
                          fontSize: 17,
                          height: 1.7,
                          color: m.mine ? Colors.black : Colors.white)),
                ),
              );
            },
          ),
        ),
        if (_listening || _thinking)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
                _thinking
                    ? _lang.t('thinking')
                    : (_partial.isEmpty ? _lang.t('listening') : _partial),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: _gold)),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _chatCtrl,
                  decoration: InputDecoration(
                    hintText: '${_lang.t('chat')}…',
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28)),
                    filled: true,
                    fillColor: _card,
                  ),
                  onSubmitted: (v) {
                    if (v.trim().isEmpty) return;
                    _chatCtrl.clear();
                    _handle(v.trim());
                  },
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () {
                  final v = _chatCtrl.text.trim();
                  if (v.isEmpty) return;
                  _chatCtrl.clear();
                  _handle(v);
                },
                style: FilledButton.styleFrom(
                    backgroundColor: _green2,
                    shape: const CircleBorder(),
                    padding: const EdgeInsets.all(16)),
                child: const Icon(Icons.send),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _drawerItem(IconData icon, String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      child: ListTile(
        leading: Icon(icon, color: _green2),
        title: Text(label, style: const TextStyle(fontSize: 17)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        tileColor: _card,
        onTap: onTap,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: _langNotifier,
      builder: (context, code, _) {
        final lang = _langByCode(code);
        return Directionality(
          textDirection: lang.rtl ? TextDirection.rtl : TextDirection.ltr,
          child: Scaffold(
            appBar: AppBar(
              backgroundColor: _bg,
              foregroundColor: Colors.white,
              title: Text(_assistantName,
                  style: const TextStyle(fontWeight: FontWeight.bold)),
              actions: [
                IconButton(
                  icon: const Icon(Icons.language),
                  tooltip: lang.t('language'),
                  onPressed: () => _open(const SettingsPage()),
                ),
                IconButton(
                  icon: const Icon(Icons.settings),
                  tooltip: lang.t('settings'),
                  onPressed: () => _open(const SettingsPage()),
                ),
              ],
            ),
            drawer: Drawer(
              backgroundColor: _bg,
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  const SizedBox(height: 48),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_assistantName,
                            style: const TextStyle(
                                fontSize: 30, fontWeight: FontWeight.bold)),
                        const Text('علی کا مددگار · v3.4.1',
                            style: TextStyle(color: Colors.white60)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  _drawerItem(Icons.home, lang.t('home'), () {
                    Navigator.pop(context);
                    setState(() => _tab = 0);
                  }),
                  _drawerItem(Icons.center_focus_strong, lang.t('scan'), () {
                    Navigator.pop(context);
                    setState(() => _tab = 1);
                  }),
                  _drawerItem(Icons.psychology, lang.t('memories'), () {
                    Navigator.pop(context);
                    setState(() => _tab = 3);
                  }),
                  _drawerItem(Icons.chat_bubble_outline, lang.t('chat'), () {
                    Navigator.pop(context);
                    setState(() => _tab = 4);
                  }),
                  _drawerItem(Icons.language,
                      '${lang.t('language')}: ${lang.native}', () {
                    Navigator.pop(context);
                    _open(const SettingsPage());
                  }),
                  _drawerItem(Icons.settings, lang.t('settings'), () {
                    Navigator.pop(context);
                    _open(const SettingsPage());
                  }),
                ],
              ),
            ),
            body: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF0A1B45), _bg],
                ),
              ),
              child: _tab == 0
                  ? _homeTab()
                  : _tab == 1
                      ? _scanTab()
                      : _tab == 3
                          ? const NotesPage()
                          : _chatTab(),
            ),
            floatingActionButton: FloatingActionButton(
              onPressed: _toggleListen,
              backgroundColor: _listening ? Colors.red : _green2,
              child: Icon(_listening ? Icons.stop : Icons.mic,
                  color: Colors.white, size: 30),
            ),
            floatingActionButtonLocation:
                FloatingActionButtonLocation.centerDocked,
            bottomNavigationBar: BottomAppBar(
              color: const Color(0xFF08122B),
              shape: const CircularNotchedRectangle(),
              notchMargin: 8,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _navBtn(Icons.home, lang.t('home'), 0),
                  _navBtn(Icons.center_focus_strong, lang.t('scan'), 1),
                  const SizedBox(width: 56),
                  _navBtn(Icons.psychology, lang.t('memories'), 3),
                  _navBtn(Icons.chat_bubble_outline, lang.t('chat'), 4),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _navBtn(IconData icon, String label, int tab) {
    final selected = _tab == tab;
    return InkWell(
      onTap: () => setState(() => _tab = tab),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: selected ? _green2 : Colors.white54),
            Text(label,
                style: TextStyle(
                    fontSize: 11,
                    color: selected ? _green2 : Colors.white54)),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: ActionChip(
        label: Text(label, style: const TextStyle(fontSize: 15)),
        backgroundColor: _card,
        side: const BorderSide(color: _gold),
        onPressed: onTap,
      ),
    );
  }
}


/// نوٹس اور یاد دہانیاں — فون میں محفوظ، مفت۔
class NotesPage extends StatefulWidget {
  const NotesPage({super.key});
  @override
  State<NotesPage> createState() => _NotesPageState();
}

class _NotesPageState extends State<NotesPage> {
  List<String> _notes = [];
  List<String> _reminders = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    setState(() {
      _notes = p.getStringList('notes') ?? [];
      _reminders = p.getStringList('reminders') ?? [];
    });
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList('notes', _notes);
    await p.setStringList('reminders', _reminders);
  }

  Future<void> _addDialog(bool reminder) async {
    final ctrl = TextEditingController();
    TimeOfDay? time;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setS) => AlertDialog(
          title: Text(reminder ? 'نئی یاد دہانی' : 'نیا نوٹ'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: ctrl,
                decoration: const InputDecoration(
                  hintText: 'یہاں لکھیں…',
                  border: OutlineInputBorder(),
                ),
              ),
              if (reminder)
                TextButton.icon(
                  icon: const Icon(Icons.access_time),
                  label: Text(
                    time == null
                        ? 'وقت چنیں (اختیاری)'
                        : 'وقت: ${time!.format(ctx)}',
                  ),
                  onPressed: () async {
                    final picked = await showTimePicker(
                      context: ctx,
                      initialTime: TimeOfDay.now(),
                    );
                    if (picked != null) setS(() => time = picked);
                  },
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('نہیں'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('محفوظ کریں'),
            ),
          ],
        ),
      ),
    );
    if (ok == true && ctrl.text.trim().isNotEmpty) {
      setState(() {
        if (reminder) {
          final t = time == null ? '' : ' — ${time!.format(context)}';
          _reminders.add('${ctrl.text.trim()}$t');
        } else {
          _notes.add(ctrl.text.trim());
        }
      });
      await _save();
    }
  }

  Widget _section(String title, List<String> items, bool reminder) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: _gold,
                ),
              ),
            ),
            IconButton(
              icon: const Icon(Icons.add_circle, color: _green2, size: 30),
              onPressed: () => _addDialog(reminder),
            ),
          ],
        ),
        if (items.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'ابھی کچھ محفوظ نہیں۔ آواز سے کہیں: نوٹ لکھو… یا یاد دہانی لگاؤ…',
              style: TextStyle(color: Colors.white60, height: 1.7),
            ),
          ),
        ...items.asMap().entries.map(
          (e) => Card(
            color: _card,
            child: ListTile(
              leading: Icon(reminder ? Icons.alarm : Icons.note, color: _gold),
              title: Text(
                e.value,
                style: const TextStyle(fontSize: 16, height: 1.6),
              ),
              trailing: IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                onPressed: () async {
                  setState(() => items.removeAt(e.key));
                  await _save();
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        title: const Text('نوٹس اور یاد دہانیاں'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section('⏰ یاد دہانیاں', _reminders, true),
          _section('📝 نوٹس', _notes, false),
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
  final _tts = FlutterTts();
  double _pitch = 1.35;
  double _rate = 0.42;
  String _voiceName = 'نرم آواز';
  bool _onlineVoice = true;
  bool _bgService = false;
  String _langCode = 'ur';
  String _voiceStatus = '';
  final _player = AudioPlayer();

  static const _voices = _voicePresets;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      await _applyTtsVoice(_tts);
    } catch (_) {}
    try {
      final p = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _ctrl.text = _prefsString(p, 'gemini_key', '');
        _onlineVoice = _prefsBool(p, 'online_voice', true);
        _bgService = _prefsBool(p, 'bg_service', false);
        _langCode = _prefsString(p, 'app_language', 'ur');
        _pitch = _prefsDouble(p, 'voice_pitch', 1.35);
        _rate = _prefsDouble(p, 'voice_rate', 0.42);
        final saved = _prefsString(p, 'voice_name', 'نرم آواز');
        _voiceName = _voices.containsKey(saved) ? saved : 'نرم آواز';
      });
    } catch (_) {
      if (mounted) {
        setState(
          () => _voiceStatus =
              '⚠️ سیٹنگز پڑھنے میں خرابی آئی، طے شدہ سیٹنگز چل رہی ہیں',
        );
      }
    }
  }

  Future<void> _saveVoice() async {
    final p = await SharedPreferences.getInstance();
    await p.setDouble('voice_pitch', _pitch);
    await p.setDouble('voice_rate', _rate);
    await p.setString('voice_name', _voiceName);
  }

  Future<void> _testVoice() async {
    await _tts.stop();
    await _player.stop();
    if (_onlineVoice) {
      if (mounted) {
        setState(() => _voiceStatus = '⏳ آن لائن آواز لا رہا ہوں…');
      }
      final result = await _speakOnline(
        _langByCode(_langCode).sample,
        _player,
        preset: _voiceName,
        forTest: true,
      );
      if (mounted) {
        setState(
          () => _voiceStatus = result.ok
              ? '✅ ${result.message} ($_voiceName)'
                    '${result.notice.isEmpty ? '' : '\n${result.notice}'}'
              : '⚠️ آن لائن آواز نہیں آئی (${result.message})، '
                    'فون والی آواز چل رہی ہے',
        );
      }
      if (result.ok) return;
    } else if (mounted) {
      setState(() => _voiceStatus = 'فون والی آواز چل رہی ہے ($_voiceName)');
    }
    await _applyTtsVoice(_tts, preset: _voiceName, pitch: _pitch, rate: _rate);
    await _tts.speak(_langByCode(_langCode).sample);
  }

  Future<void> _setBackground(bool on) async {
    try {
      final p = await SharedPreferences.getInstance();
      if (on) {
        // اجازتیں صاف مانگیں، زبردستی نہیں۔
        await p.setBool('bg_service', true);
        await _configureBackgroundService().timeout(
          const Duration(seconds: 10),
        );
        await FlutterBackgroundService().startService().timeout(
          const Duration(seconds: 10),
        );
      } else {
        await p.setBool('bg_service', false);
        FlutterBackgroundService().invoke('stop');
      }
      if (mounted) setState(() => _bgService = on);
    } catch (_) {
      // سروس نہ لگے تو ایپ بند نہیں ہوگی، وجہ اسکرین پر آئے گی۔
      try {
        final p = await SharedPreferences.getInstance();
        await p.setBool('bg_service', false);
      } catch (_) {}
      if (mounted) {
        setState(() {
          _bgService = false;
          _voiceStatus =
              '⚠️ بیک گراؤنڈ سروس نہیں چل سکی، ایپ عام طریقے سے چلے گی';
        });
      }
    }
  }

  Future<void> _chooseLanguage() async {
    final chosen = await showDialog<AppLang>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('🌍 زبان چنیں'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _langs.length,
            itemBuilder: (_, i) {
              final l = _langs[i];
              return ListTile(
                leading: Icon(
                  l.code == _langCode
                      ? Icons.check_circle
                      : Icons.circle_outlined,
                  color: l.code == _langCode ? _gold : Colors.white38,
                ),
                title: Text(l.native,
                    style: const TextStyle(fontSize: 18)),
                subtitle: Text(l.english),
                onTap: () => Navigator.pop(ctx, l),
              );
            },
          ),
        ),
      ),
    );
    if (chosen == null) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('app_language', chosen.code);
    _langNotifier.value = chosen.code;
    if (mounted) setState(() => _langCode = chosen.code);
    await _testVoice();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _green,
        foregroundColor: Colors.white,
        title: const Text('سیٹنگز'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          const Text(
            '🌍 زبان چنیں (32 زبانیں)',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: _gold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'زبان بدلنے سے انٹرفیس، سننا، بولنا اور Gemini کا جواب '
            'اسی زبان میں ہو جائے گا۔ پسند فون میں محفوظ رہے گی۔',
            style: TextStyle(fontSize: 16, height: 1.9),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: _chooseLanguage,
            icon: const Icon(Icons.language, color: _gold),
            label: Text(
              '${_langByCode(_langCode).native} · ${_langByCode(_langCode).english}',
              style: const TextStyle(fontSize: 17),
            ),
            style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16)),
          ),
          const SizedBox(height: 30),
          const Text(
            '🔑 ذہین جواب، کیمرہ نظر اور خوبصورت آواز (اختیاری، بالکل مفت)',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: _gold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'بغیر key کے بھی ایپ پوری چلتی ہے اور خوبصورت اردو آواز بھی آتی ہے۔ ذہین گفتگو اور تصویر دیکھنے کے لیے مفت Gemini key لگائیں:\n'
            '1) براؤزر میں aistudio.google.com کھولیں\n'
            '2) اپنے Google اکاؤنٹ سے لاگ اِن کریں\n'
            '3) "Get API key" دبائیں، پھر "Create API key"\n'
            '4) key کاپی کر کے نیچے خانے میں پیسٹ کریں اور محفوظ کریں\n'
            'key صرف آپ کے فون میں رہتی ہے، کسی کو نہ بھیجیں۔',
            style: TextStyle(fontSize: 16, height: 1.9),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _ctrl,
            textDirection: TextDirection.ltr,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'Gemini API key',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: _green2),
            onPressed: () async {
              final p = await SharedPreferences.getInstance();
              await p.setString('gemini_key', _ctrl.text.trim());
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('key محفوظ ہو گئی')),
                );
              }
            },
            child: const Text('key محفوظ کریں', style: TextStyle(fontSize: 17)),
          ),
          const SizedBox(height: 30),
          const Text(
            '🎙️ دوست کی آواز چنیں',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: _gold,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: _voices.entries
                .map(
                  (e) => ChoiceChip(
                    label: Text(e.key, style: const TextStyle(fontSize: 16)),
                    selected: _voiceName == e.key,
                    selectedColor: _gold,
                    onSelected: (_) async {
                      setState(() {
                        _voiceName = e.key;
                        _pitch = e.value[0];
                        _rate = e.value[1];
                      });
                      await _saveVoice();
                      await _testVoice();
                    },
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 14),
          Text('آواز کی اونچائی: ${_pitch.toStringAsFixed(2)}'),
          Slider(
            value: _pitch,
            min: 0.5,
            max: 1.8,
            activeColor: _gold,
            onChanged: (v) => setState(() => _pitch = v),
            onChangeEnd: (_) => _saveVoice(),
          ),
          Text('بولنے کی رفتار: ${_rate.toStringAsFixed(2)}'),
          Slider(
            value: _rate,
            min: 0.3,
            max: 0.8,
            activeColor: _gold,
            onChanged: (v) => setState(() => _rate = v),
            onChangeEnd: (_) => _saveVoice(),
          ),
          OutlinedButton.icon(
            onPressed: _testVoice,
            icon: const Icon(Icons.volume_up, color: _gold),
            label: const Text('آواز آزمائیں', style: TextStyle(fontSize: 16)),
          ),
          if (_voiceStatus.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              _voiceStatus,
              style: const TextStyle(fontSize: 16, height: 1.8, color: _gold),
            ),
          ],
          const SizedBox(height: 18),
          SwitchListTile(
            title: const Text(
              '🌐 Online Khoobsurat Aawaz',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            subtitle: const Text(
              'آن ہو تو Microsoft کی مفت پاکستانی اردو آواز آئے گی '
              '(عظمیٰ/اسد)، اس کے لیے کوئی key نہیں چاہیے۔ '
              'صرف جواب کا متن آواز بننے کے لیے Microsoft کو جاتا ہے؛ '
              'آپ کے نوٹس فون میں ہی رہتے ہیں۔ '
              'یہ آواز نہ آئے تو Gemini key والی آواز، پھر پرانی آن لائن '
              'آواز، اور آخر میں فون والی آواز چلے گی۔',
              style: TextStyle(height: 1.8),
            ),
            value: _onlineVoice,
            activeColor: _gold,
            onChanged: (v) async {
              setState(() => _onlineVoice = v);
              final p = await SharedPreferences.getInstance();
              await p.setBool('online_voice', v);
              await _testVoice();
            },
          ),
          SwitchListTile(
            title: const Text(
              '🔋 Background mein chalao',
              style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
            ),
            subtitle: const Text(
              'آن ہو تو ایپ بند یا چھوٹی کرنے پر بھی دوست چلتا رہے گا '
              'اور نوٹیفکیشن میں ”دوست سن رہا ہے“ نظر آئے گا۔ '
              'اس سے بیٹری کچھ زیادہ لگے گی۔',
              style: TextStyle(height: 1.8),
            ),
            value: _bgService,
            activeColor: _gold,
            onChanged: _setBackground,
          ),
          const SizedBox(height: 30),
          const Text(
            '🔒 آپ کا ڈیٹا، صرف آپ کے فون میں',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: _gold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'یہ ایپ صرف آپ کے موبائل میں رہتی ہے۔ ہمارا کوئی سرور نہیں، '
            'کوئی ٹریکنگ نہیں، اور آپ کا کوئی ڈیٹا کہیں اپ لوڈ نہیں ہوتا۔ '
            'آپ کے نوٹس، یاد دہانیاں، سیٹنگز اور Gemini key — سب صرف '
            'آپ کے فون کی اپنی میموری میں محفوظ رہتے ہیں۔\n\n'
            'صرف ایک بات واضح رہے: جب آپ خود Gemini سے سوال پوچھیں یا '
            'تصویر دکھائیں تو وہ سوال یا تصویر Google Gemini کو جاتی ہے، '
            'اور خوبصورت آواز کے لیے صرف جواب کا متن Microsoft کو جاتا ہے۔ '
            'key صرف فون میں رہتی ہے۔ '
            'اگر آپ key نہ لگائیں اور آن لائن آواز بند رکھیں تو ایپ مکمل '
            'آف لائن چلتی ہے اور آپ کا ڈیٹا فون سے باہر بالکل نہیں جاتا۔',
            style: TextStyle(fontSize: 16, height: 1.9),
          ),
          const SizedBox(height: 30),
          const Text(
            '🗣️ آواز کی کمانڈز',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: _gold,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            '• کچھ بھی پوچھیں (key ہو تو ذہین جواب)\n'
            '• تصویر دیکھو / یہ کیا ہے؟ (کیمرہ کھلے گا)\n'
            '• وقت کیا ہے؟ / آج کی تاریخ\n'
            '• لطیفہ سناؤ / آیت سناؤ / حدیث سناؤ / قول سناؤ\n'
            '• پانچ جمع تین کتنے ہوئے؟\n'
            '• نوٹ لکھو کہ… / میرے نوٹس بتاؤ / نوٹ مٹاؤ\n'
            '• یاد دہانی لگاؤ کہ… / میری یاد دہانیاں بتاؤ\n'
            '• تلاش کرو … (گوگل کھلے گا)\n'
            '• یوٹیوب کھولو / واٹس ایپ کھولو / فیس بک کھولو\n'
            '• کال کرو 0300… / پیغام بھیجو',
            style: TextStyle(fontSize: 16, height: 1.9),
          ),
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
    'صفر': 0,
    'ایک': 1,
    'دو': 2,
    'تین': 3,
    'چار': 4,
    'پانچ': 5,
    'چھ': 6,
    'سات': 7,
    'آٹھ': 8,
    'نو': 9,
    'دس': 10,
    'گیارہ': 11,
    'بارہ': 12,
    'تیرہ': 13,
    'چودہ': 14,
    'پندرہ': 15,
    'سولہ': 16,
    'سترہ': 17,
    'اٹھارہ': 18,
    'انیس': 19,
    'بیس': 20,
    'تیس': 30,
    'چالیس': 40,
    'پچاس': 50,
    'ساٹھ': 60,
    'ستر': 70,
    'اسی': 80,
    'نوے': 90,
    'سو': 100,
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
      final period = now.hour < 12
          ? 'صبح'
          : (now.hour < 17 ? 'دوپہر' : (now.hour < 20 ? 'شام' : 'رات'));
      return 'علی، اس وقت $period کے $h بج کر ${now.minute} منٹ ہوئے ہیں۔';
    }
    if (has(['تاریخ', 'آج کیا دن', 'date', 'tareekh'])) {
      const days = ['پیر', 'منگل', 'بدھ', 'جمعرات', 'جمعہ', 'ہفتہ', 'اتوار'];
      const months = [
        'جنوری',
        'فروری',
        'مارچ',
        'اپریل',
        'مئی',
        'جون',
        'جولائی',
        'اگست',
        'ستمبر',
        'اکتوبر',
        'نومبر',
        'دسمبر',
      ];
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
    if (has(['یاد رکھو', 'yaad rakho'])) {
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

    // نوٹس
    if (has(['نوٹ لکھو', 'نوٹ کرو', 'note likho'])) {
      var note = raw.replaceAll(RegExp(r'نوٹ لکھو|نوٹ کرو|کہ'), '').trim();
      if (note.isEmpty) note = raw;
      final notes = prefs.getStringList('notes') ?? [];
      notes.add(note);
      await prefs.setStringList('notes', notes);
      return 'ٹھیک ہے علی، نوٹ لکھ لیا: $note';
    }
    if (has(['میرے نوٹس', 'نوٹس بتاؤ', 'نوٹ سناؤ'])) {
      final notes = prefs.getStringList('notes') ?? [];
      if (notes.isEmpty) return 'علی، ابھی کوئی نوٹ محفوظ نہیں ہے۔';
      return 'آپ کے نوٹس یہ ہیں: ${notes.join('۔ ')}';
    }
    if (has(['نوٹ مٹاؤ', 'نوٹس ختم', 'نوٹ ختم'])) {
      await prefs.remove('notes');
      return 'تمام نوٹس مٹا دیے، علی۔';
    }
    // یاد دہانیاں (وقت سمیت محفوظ)
    if (has(['یاد دہانی لگاؤ', 'یاد دہانی لکھو'])) {
      var rem = raw
          .replaceAll(RegExp(r'یاد دہانی لگاؤ|یاد دہانی لکھو|کہ'), '')
          .trim();
      if (rem.isEmpty) rem = raw;
      final rems = prefs.getStringList('reminders') ?? [];
      rems.add(rem);
      await prefs.setStringList('reminders', rems);
      return 'ٹھیک ہے علی، یاد دہانی لگا دی: $rem';
    }
    if (has(['میری یاد دہانیاں', 'یاد دہانیاں بتاؤ', 'یاد دہانیاں سناؤ'])) {
      final rems = prefs.getStringList('reminders') ?? [];
      if (rems.isEmpty) return 'علی، ابھی کوئی یاد دہانی محفوظ نہیں ہے۔';
      return 'آپ کی یاد دہانیاں یہ ہیں: ${rems.join('۔ ')}';
    }
    if (has(['یاد دہانیاں ختم', 'یاد دہانی مٹاؤ'])) {
      await prefs.remove('reminders');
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
          final ok = await launchUrl(
            Uri.parse(e.key),
            mode: LaunchMode.externalApplication,
          );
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
      'جمع': '+',
      'plus': '+',
      '+': '+',
      'تفریق': '-',
      'minus': '-',
      'منفی': '-',
      'ضرب': '×',
      'multiply': '×',
      'گنا': '×',
      'تقسیم': '÷',
      'divide': '÷',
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

  // تازہ ترین Flash ماڈل؛ ایک بند ہو جائے تو اگلا خود آزمایا جائے گا۔
  static const _models = [
    'gemini-flash-latest',
    'gemini-2.5-flash',
    'gemini-2.0-flash',
  ];
  static Future<String> _persona() async {
    final lang = await _currentLang();
    return "You are Dost, the voice assistant of Ali. Always reply in "
        '${lang.english} (${lang.native}), briefly (two or three sentences), '
        'warmly, addressing him as Ali. The reply will be spoken aloud, '
        'so do not use markdown, symbols or lists.';
  }

  /// نتیجہ: جواب یا اصل وجہ اردو میں۔ key کبھی لاگ نہیں ہوتی۔
  static Future<({String? text, String? error})> _geminiCall(
    String key,
    List<Map<String, dynamic>> contents,
  ) async {
    String lastError = 'معذرت علی، جواب نہیں آیا۔ دوبارہ کوشش کریں۔';
    for (final model in _models) {
      try {
        final res = await http
            .post(
              Uri.parse(
                'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent',
              ),
              headers: {
                'Content-Type': 'application/json',
                'x-goog-api-key': key.trim(),
              },
              body: jsonEncode({
                'systemInstruction': {
                  'parts': [
                    {'text': await _persona()},
                  ],
                },
                'contents': contents,
              }),
            )
            .timeout(const Duration(seconds: 60));
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body) as Map<String, dynamic>;
          final parts = data['candidates']?[0]?['content']?['parts'] as List?;
          final text = (parts ?? [])
              .map((e) => (e as Map)['text'] ?? '')
              .join(' ')
              .replaceAll('*', '')
              .trim();
          if (text.isNotEmpty) return (text: text, error: null);
          lastError = 'معذرت علی، جواب خالی آیا۔ دوبارہ پوچھیں۔';
          continue;
        }
        // اصل وجہ پہچانیں تاکہ علی کو صاف پتہ چلے۔
        final body = res.body.toLowerCase();
        if (res.statusCode == 400 || res.statusCode == 403) {
          if (body.contains('api key') || body.contains('api_key')) {
            return (
              text: null,
              error:
                  'معذرت علی، Gemini key درست نہیں لگ رہی۔ '
                  'سیٹنگز میں key دوبارہ دیکھ کر ڈالیں، '
                  'شروع یا آخر میں خالی جگہ نہ ہو۔',
            );
          }
          lastError =
              'معذرت علی، سوال قبول نہیں ہوا (${res.statusCode})۔ '
              'دوبارہ کوشش کریں۔';
        } else if (res.statusCode == 404) {
          // یہ ماڈل بند ہو گیا ہے، اگلا آزمائیں۔
          lastError =
              'معذرت علی، Gemini ماڈل کا مسئلہ ہے۔ '
              'ایپ تازہ کر کے دوبارہ کوشش کریں۔';
          continue;
        } else if (res.statusCode == 429) {
          return (
            text: null,
            error:
                'معذرت علی، آج کی مفت حد پوری ہو گئی ہے۔ '
                'کچھ دیر بعد دوبارہ کوشش کریں۔',
          );
        } else if (res.statusCode >= 500) {
          lastError =
              'معذرت علی، Google کی طرف سے مسئلہ ہے '
              '(${res.statusCode})۔ کچھ دیر بعد کوشش کریں۔';
        } else {
          lastError = 'معذرت علی، جواب نہیں آیا (${res.statusCode})۔';
        }
      } on TimeoutException {
        return (
          text: null,
          error:
              'معذرت علی، انٹرنیٹ بہت سست ہے، جواب وقت پر نہیں آیا۔ '
              'انٹرنیٹ تیز ہو تو دوبارہ پوچھیں۔',
        );
      } catch (_) {
        return (
          text: null,
          error:
              'معذرت علی، انٹرنیٹ نہیں چل رہا لگتا ہے۔ '
              'انٹرنیٹ چیک کر کے دوبارہ پوچھیں۔',
        );
      }
    }
    return (text: null, error: lastError);
  }

  /// ذہین گفتگو — پچھلی باتیں یاد رکھ کر۔
  static Future<({String? text, String? error})> geminiChat(
    String key,
    String question,
    List<Map<String, String>> history,
  ) {
    final contents = <Map<String, dynamic>>[
      for (final h in history)
        {
          'role': h['role'],
          'parts': [
            {'text': h['text']},
          ],
        },
      {
        'role': 'user',
        'parts': [
          {'text': question},
        ],
      },
    ];
    return _geminiCall(key, contents);
  }

  /// کیمرہ نظر — تصویر دیکھ کر اردو میں بتانا۔
  static Future<({String? text, String? error})> geminiVision(
    String key,
    String base64Image,
    String mime,
  ) {
    return _geminiCall(key, [
      {
        'role': 'user',
        'parts': [
          {
            'text':
                'What is in this image? Tell Ali in simple words, and read '
                'any writing in it aloud. Reply in the selected language.',
          },
          {
            'inlineData': {'mimeType': mime, 'data': base64Image},
          },
        ],
      },
    ]);
  }
}
