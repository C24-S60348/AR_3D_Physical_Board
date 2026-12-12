import 'dart:async';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:ar_flutter_plugin/ar_flutter_plugin.dart';
import 'package:ar_flutter_plugin/managers/ar_session_manager.dart';
import 'package:ar_flutter_plugin/managers/ar_object_manager.dart';
import 'package:ar_flutter_plugin/managers/ar_anchor_manager.dart';
import 'package:ar_flutter_plugin/managers/ar_location_manager.dart';
import 'package:ar_flutter_plugin/datatypes/config_planedetection.dart';
import '../data/questions_data.dart';
import '../services/ar3d_api.dart';
import '../utils/ar_support.dart';
import '../utils/emulator_check.dart';

// Server topic holding the Sejarah Melaka questions for the scanned landmarks.
const _sejarahTopic = 'Tourism Melaka';

// Difficulty buckets the cards map to, as stored on the server.
const _levels = {'ASAS', 'SEDERHANA', 'APLIKASI', 'ANALISIS', 'CABARAN'};

// Map from ARCore image name → (display name, asset path, place code, level,
// checkpoint square). Each landmark is printed twice on the board — once early,
// once late — so the two scan images carry different square numbers, and the
// square is what decides how hard the questions are. See CHECKPOINTS in
// server/ar3d/db.py for the board layout.
const _placeInfo = <String, Map<String, String>>{
  'kotaafamosa-new': {
    'name': "Kota A'Famosa",
    'asset': 'assets/imagesscan/kotaafamosa-new.png',
    'place': 'kota-a-famosa',
    'topic': 'APLIKASI',
    'checkpoint': '39',
  },
  'kotaafamosa-new2': {
    'name': "Kota A'Famosa",
    'asset': 'assets/imagesscan/kotaafamosa-new2.png',
    'place': 'kota-a-famosa',
    'topic': 'APLIKASI',
    'checkpoint': '67',
  },
  'masjidcina-new': {
    'name': 'Masjid Cina Melaka',
    'asset': 'assets/imagesscan/masjidcina-new.png',
    'place': 'masjid-cina',
    'topic': 'ASAS',
    'checkpoint': '35',
  },
  'masjidcina-new2': {
    'name': 'Masjid Cina Melaka',
    'asset': 'assets/imagesscan/masjidcina-new2.png',
    'place': 'masjid-cina',
    'topic': 'ASAS',
    'checkpoint': '85',
  },
  'masjidselatmelaka-new': {
    'name': 'Masjid Selat Melaka',
    'asset': 'assets/imagesscan/masjidselatmelaka-new.png',
    'place': 'masjid-selat',
    'topic': 'SEDERHANA',
    'checkpoint': '49',
  },
  'masjidselatmelaka-new2': {
    'name': 'Masjid Selat Melaka',
    'asset': 'assets/imagesscan/masjidselatmelaka-new2.png',
    'place': 'masjid-selat',
    'topic': 'SEDERHANA',
    'checkpoint': '81',
  },
  'menaratamingsari-new': {
    'name': 'Menara Taming Sari',
    'asset': 'assets/imagesscan/menaratamingsari-new.png',
    'place': 'menara-taming-sari',
    'topic': 'APLIKASI',
    'checkpoint': '18',
  },
  'menaratamingsari-new2': {
    'name': 'Menara Taming Sari',
    'asset': 'assets/imagesscan/menaratamingsari-new2.png',
    'place': 'menara-taming-sari',
    'topic': 'APLIKASI',
    'checkpoint': '55',
  },
  'muziumsamudera-new': {
    'name': 'Muzium Samudera',
    'asset': 'assets/imagesscan/muziumsamudera-new.png',
    'place': 'muzium-samudera',
    'topic': 'ASAS',
    'checkpoint': '8',
  },
  'muziumsamudera-new2': {
    'name': 'Muzium Samudera',
    'asset': 'assets/imagesscan/muziumsamudera-new2.png',
    'place': 'muzium-samudera',
    'topic': 'ASAS',
    'checkpoint': '79',
  },
  'pantaiklebang-new': {
    'name': 'Pantai Klebang',
    'asset': 'assets/imagesscan/pantaiklebang-new.png',
    'place': 'pantai-klebang',
    'topic': 'ANALISIS',
    'checkpoint': '25',
  },
  // The same square 25 card with its sign reading "PANTAI KLEBANG" instead
  // of "PINTU GERBANG", for boards printed after that fix. The original stays
  // so boards already printed keep scanning.
  'pantaiklebang-new-v2': {
    'name': 'Pantai Klebang',
    'asset': 'assets/imagesscan/pantaiklebang-new-v2.png',
    'place': 'pantai-klebang',
    'topic': 'ANALISIS',
    'checkpoint': '25',
  },
  'pantaiklebang-new2': {
    'name': 'Pantai Klebang',
    'asset': 'assets/imagesscan/pantaiklebang-new2.png',
    'place': 'pantai-klebang',
    'topic': 'ANALISIS',
    'checkpoint': '93',
  },
  'stadiumhangjebat-new': {
    'name': 'Stadium Hang Jebat',
    'asset': 'assets/imagesscan/stadiumhangjebat-new.png',
    'place': 'stadium-hang-jebat',
    'topic': 'CABARAN',
    'checkpoint': '71',
  },
  'stadiumhangjebat-new2': {
    'name': 'Stadium Hang Jebat',
    'asset': 'assets/imagesscan/stadiumhangjebat-new2.png',
    'place': 'stadium-hang-jebat',
    'topic': 'CABARAN',
    'checkpoint': '98',
  },
};

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen>
    with TickerProviderStateMixin {
  ARSessionManager? _sessionManager;

  String _playerName = '';
  String _topic = 'Sejarah Melaka';

  bool _isEmulator = false;
  ArSupport _arSupport = ArSupport.ready;
  bool _deviceChecked = false;

  // Flip card state
  bool _showingFlipCard = false;
  bool _isHandlingDetection = false;
  bool _openingSurvey = false;
  bool _cameraActive = true;
  int _cameraGeneration = 0;
  int _detectionGeneration = 0;
  String? _detectedImageName;
  // The image the user just dismissed with "Bukan, Imbas Semula" — ignored
  // until a different image is detected, so aiming at the same card the
  // camera is still pointed at doesn't immediately re-trigger it.
  String? _ignoredImageName;
  // Questions already shown this session, so a square scanned again draws a
  // different question while unseen ones remain.
  final Set<int> _askedQuestionIds = {};
  Timer? _scanTipsTimer;
  bool _showScanTips = false;
  late AnimationController _flipController;
  late Animation<double> _flipAnim;

  // Question card state
  bool _showingQuestion = false;
  int _score = 0;
  int _questionsAnswered = 0;
  Question? _currentQuestion;
  final TextEditingController _answerController = TextEditingController();
  String? _submittedAnswer;
  bool? _answerCorrect;
  // The public question API hides the answers, so the server tells us what the
  // correct one was when it grades a submission.
  String? _revealedAnswer;
  bool _answered = false;
  bool _submittingAnswer = false;
  ImageProvider? _frozenFrame;

  // One scan per turn: after a question the scanner stays locked on the
  // "Giliran seterusnya" card until the player confirms they have moved.
  bool _turnLocked = false;
  int? _lastAnsweredSquare;

  late AnimationController _cardAnimController;
  late Animation<double> _cardScale;

  static const _red = Color(0xFF8B1A1A);

  @override
  void initState() {
    super.initState();

    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _flipAnim = Tween<double>(begin: 0, end: pi).animate(
      CurvedAnimation(parent: _flipController, curve: Curves.easeInOut),
    );

    _cardAnimController = AnimationController(
      duration: const Duration(milliseconds: 350),
      vsync: this,
    );
    _cardScale = CurvedAnimation(
      parent: _cardAnimController,
      curve: Curves.elasticOut,
    );

    _checkDeviceSupport();
  }

  Future<void> _checkDeviceSupport() async {
    final emulator = await isRunningOnEmulator();
    // Play only installs the app on ARCore devices, but sideloads and a missing
    // Play Services for AR still happen, so confirm before building an ARView
    // that would never detect a card.
    final support = emulator ? ArSupport.unsupported : await checkArSupport();
    if (mounted) {
      setState(() {
        _isEmulator = emulator;
        _arSupport = support;
        _deviceChecked = true;
      });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments as Map?;
    if (args != null) {
      _playerName = args['playerName'] as String? ?? '';
      _topic = args['topic'] as String? ?? 'Sejarah Melaka';
    }
  }

  @override
  void dispose() {
    _scanTipsTimer?.cancel();
    _sessionManager?.dispose();
    _answerController.dispose();
    _flipController.dispose();
    _cardAnimController.dispose();
    super.dispose();
  }

  void _onARViewCreated(
    ARSessionManager sessionManager,
    ARObjectManager objectManager,
    ARAnchorManager anchorManager,
    ARLocationManager locationManager,
  ) {
    if (!_cameraActive) {
      sessionManager.dispose();
      return;
    }
    _sessionManager = sessionManager;
    sessionManager.onInitialize(
      showAnimatedGuide: false,
      showPlanes: false,
      showFeaturePoints: false,
      handleTaps: false,
    );
    // A card rejected with "Bukan, Imbas Semula" must be skipped on the
    // platform side too, or Android would report it and then nothing else.
    final ignored = _ignoredImageName;
    if (ignored != null) {
      sessionManager.setIgnoredImage(ignored);
    }
    _restartScanTipsTimer();
    sessionManager.onImageDetected = (String imageName) {
      if (!_isHandlingDetection &&
          !_showingFlipCard &&
          !_showingQuestion &&
          mounted &&
          _normalizeImageName(imageName) != _ignoredImageName) {
        _scheduleFlipCard(imageName);
      }
    };
  }

  static String _normalizeImageName(String raw) =>
      raw.toLowerCase().replaceAll(RegExp(r'\.(png|jpg|jpeg)$'), '');

  // Android and iOS only report a card once it has stayed inside the
  // viewfinder for a full second, so no further wait is needed here.
  static const _aimDelay = Duration.zero;

  // How long the camera may look without finding a card before the scanner
  // shows tips and offers to pick the square by hand.
  static const _scanTipsAfter = Duration(seconds: 8);

  void _restartScanTipsTimer() {
    _scanTipsTimer?.cancel();
    _showScanTips = false;
    _scanTipsTimer = Timer(_scanTipsAfter, () {
      if (mounted && _cameraActive && !_showingFlipCard && !_showingQuestion) {
        setState(() => _showScanTips = true);
      }
    });
  }

  void _stopScanTips() {
    _scanTipsTimer?.cancel();
    _showScanTips = false;
  }

  /// Lets the player name the square when the camera cannot read it. Goes
  /// through the same confirmation and question flow as a scanned card.
  Future<void> _pickSquareManually() async {
    // One entry per square: some squares have more than one scan image.
    final seenSquares = <String>{};
    final entries = _placeInfo.entries
        .where((entry) => seenSquares.add(entry.value['checkpoint']!))
        .toList()
      ..sort(
        (a, b) => int.parse(a.value['checkpoint']!).compareTo(
          int.parse(b.value['checkpoint']!),
        ),
      );
    final imageName = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetContext).size.height * 0.7,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text(
                  'Pilih petak anda',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  children: [
                    for (final entry in entries)
                      ListTile(
                        leading: CircleAvatar(
                          backgroundColor: _red,
                          foregroundColor: Colors.white,
                          child: Text(entry.value['checkpoint']!),
                        ),
                        title: Text(entry.value['name']!),
                        onTap: () => Navigator.pop(sheetContext, entry.key),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (imageName == null ||
        !mounted ||
        _isHandlingDetection ||
        _showingFlipCard ||
        _showingQuestion) {
      return;
    }
    _ignoredImageName = null;
    _stopScanTips();
    _isHandlingDetection = true;
    _triggerFlipCard(imageName);
  }

  void _scheduleFlipCard(String imageName) {
    // A different card is being aimed at, so the last dismissed one no
    // longer needs to be ignored.
    _ignoredImageName = null;
    _isHandlingDetection = true;
    _stopScanTips();
    final cameraGeneration = _cameraGeneration;
    Future.delayed(_aimDelay, () {
      if (!mounted ||
          cameraGeneration != _cameraGeneration ||
          _showingFlipCard ||
          _showingQuestion) {
        _isHandlingDetection = false;
        return;
      }
      _triggerFlipCard(imageName);
    });
  }

  Future<void> _triggerFlipCard(String imageName) async {
    _isHandlingDetection = true;
    final generation = ++_detectionGeneration;

    final normalizedName = _normalizeImageName(imageName);
    final scannedSquare = int.tryParse(
      _placeInfo[normalizedName]?['checkpoint'] ?? '',
    );
    // The same square cannot be scored twice in a row; the player must move.
    if (scannedSquare != null && scannedSquare == _lastAnsweredSquare) {
      _ignoredImageName = normalizedName;
      _isHandlingDetection = false;
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Petak $scannedSquare baru sahaja dijawab. '
              'Gerakkan pemain ke petak lain dahulu.',
            ),
          ),
        );
      }
      return;
    }
    ImageProvider? frozen;
    try {
      frozen = await _sessionManager?.snapshot();
    } catch (_) {}

    if (!mounted || generation != _detectionGeneration) {
      _isHandlingDetection = false;
      return;
    }

    // Removing ARView releases ARCore and the camera while the result is shown.
    setState(() {
      _frozenFrame = frozen;
      _cameraActive = false;
      _sessionManager = null;
    });

    final place = _placeInfo[normalizedName]?['place'];
    // The card sets the difficulty (ASAS..CABARAN); the topic picked on the
    // home screen sets the subject. Only Tourism Melaka is answered from the
    // landmark's own bank.
    final cardLevel = _placeInfo[normalizedName]?['topic'];
    final checkpoint = int.tryParse(
      _placeInfo[normalizedName]?['checkpoint'] ?? '',
    );
    final wantsSejarah = _topic == _sejarahTopic;
    // Level buckets only exist under the secondary-school bank on the server;
    // Primary and Higher Education are drawn whole.
    final useLevel =
        _topic == 'Maths for Secondary Students' &&
        cardLevel != null &&
        _levels.contains(cardLevel);

    // Questions always come from the server, so a scan shows what the lecturer
    // published right now. There is no offline copy to fall back to.
    List<Question> questions = const [];
    String? failure;
    try {
      // Questions pinned to this square win: the same landmark is printed on
      // two squares, and the later one is meant to be harder. Topics whose
      // questions are not pinned yet fall through to the older behaviour.
      if (checkpoint != null) {
        final pinned = await Ar3dApi.getQuestions(
          _topic,
          checkpoint: checkpoint,
        );
        // An older server ignores the filter and returns the whole topic.
        questions = pinned.where((q) => q.checkpoint == checkpoint).toList();
      }
      // Landmarks carry their own Sejarah Melaka question bank; fall back to
      // the topic bank when the server has none for this place yet.
      if (questions.isEmpty && wantsSejarah && place != null) {
        final placeQuestions = await Ar3dApi.getQuestions(
          _sejarahTopic,
          place: place,
        );
        // An older server ignores the filter and returns the whole topic.
        questions = placeQuestions.where((q) => q.place == place).toList();
      }
      if (questions.isEmpty) {
        questions = useLevel
            ? await Ar3dApi.getQuestions(_topic, level: cardLevel)
            : await Ar3dApi.getQuestions(_topic);
        if (useLevel) {
          questions = questions.where((q) => q.level == cardLevel).toList();
        }
      }
      if (questions.isEmpty) {
        failure = 'Tiada soalan untuk topik ini buat masa sekarang.';
      }
    } catch (_) {
      failure = 'Tidak dapat menghubungi pelayan. Sila semak sambungan '
          'internet anda, kemudian imbas semula.';
    }
    if (failure != null) {
      if (mounted && generation == _detectionGeneration) {
        setState(() {
          _isHandlingDetection = false;
          _frozenFrame = null;
          _cameraActive = true;
          _cameraGeneration++;
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(failure)));
      }
      return;
    }
    final unseen = questions
        .where((question) => !_askedQuestionIds.contains(question.id))
        .toList();
    final pool = unseen.isNotEmpty ? unseen : questions;
    final q = pool[Random().nextInt(pool.length)];

    if (!mounted || generation != _detectionGeneration) {
      _isHandlingDetection = false;
      return;
    }
    setState(() {
      _detectedImageName = normalizedName;
      _showingFlipCard = true;
      _currentQuestion = q;
      _answerController.clear();
      _submittedAnswer = null;
      _answerCorrect = null;
      _revealedAnswer = null;
      _answered = false;
      _submittingAnswer = false;
    });
    _isHandlingDetection = false;

    _flipController.reset();
    // Auto-flip to back after 1.8 seconds
    Future.delayed(const Duration(milliseconds: 1800), () {
      if (mounted && _showingFlipCard && generation == _detectionGeneration) {
        _flipController.forward();
      }
    });
  }

  void _goToQuestion() {
    final id = _currentQuestion?.id;
    if (id != null) _askedQuestionIds.add(id);
    setState(() {
      _showingFlipCard = false;
      _showingQuestion = true;
    });
    _cardAnimController.forward(from: 0);
  }

  void _scanAgain() {
    // "Bukan, Imbas Semula" means this specific card was wrong — remember it
    // so the scanner doesn't immediately re-detect the same card the camera
    // is still pointed at.
    _ignoredImageName = _detectedImageName;
    _detectionGeneration++;
    _isHandlingDetection = false;
    _flipController.reset();
    setState(() {
      _showingFlipCard = false;
      _showingQuestion = false;
      _frozenFrame = null;
      _detectedImageName = null;
      _currentQuestion = null;
      _answerController.clear();
      _submittedAnswer = null;
      _answerCorrect = null;
      _revealedAnswer = null;
      _answered = false;
      _submittingAnswer = false;
      _cameraActive = true;
      _cameraGeneration++;
    });
  }

  Future<void> _submitAnswer(String answer) async {
    final submitted = answer.trim();
    if (_answered || _submittingAnswer || submitted.isEmpty) return;
    final question = _currentQuestion!;
    setState(() => _submittingAnswer = true);

    var isCorrect = question.matchesAnswer(submitted);
    var revealed = question.correctAnswer;
    try {
      final result = await Ar3dApi.submitAnswer(
        playerName: _playerName,
        question: question,
        answer: submitted,
        detectedImageName: _detectedImageName,
      );
      if (result != null) {
        isCorrect = result.isCorrect;
        if (result.correctAnswer.isNotEmpty) revealed = result.correctAnswer;
      }
    } catch (_) {
      // Use local grading if the server becomes unavailable mid-session.
    }

    if (!mounted) return;
    _lastAnsweredSquare = int.tryParse(
      _placeInfo[_detectedImageName]?['checkpoint'] ?? '',
    );
    setState(() {
      _submittedAnswer = submitted;
      _answerCorrect = isCorrect;
      _revealedAnswer = revealed;
      _answered = true;
      _submittingAnswer = false;
      if (isCorrect) _score++;
      _questionsAnswered++;
    });
  }

  Future<void> _openSurvey() async {
    if (_openingSurvey) return;
    _openingSurvey = true;
    try {
      // The in-app form posts to /api/ar3d/survey, so the answers land in the
      // database and show up under Survey in the Lecturer Admin screen. A
      // Google Form would put them somewhere the admin panel cannot read.
      await Navigator.pushNamed(context, '/survey');
    } finally {
      _openingSurvey = false;
    }
  }

  void _dismissQuestion() {
    _cardAnimController.reverse().then((_) {
      if (mounted) {
        setState(() {
          _showingQuestion = false;
          _detectedImageName = null;
          _turnLocked = true;
        });
      }
    });
  }

  void _startNextTurn() {
    setState(() {
      _turnLocked = false;
      _frozenFrame = null;
      _cameraActive = true;
      _cameraGeneration++;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_deviceChecked) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_isEmulator || !_arSupport.canScan) {
      return _buildUnsupportedPlaceholder(context);
    }
    return Scaffold(
      body: Stack(
        children: [
          // AR camera
          if (_cameraActive)
            ARView(
              key: ValueKey(_cameraGeneration),
              onARViewCreated: _onARViewCreated,
              planeDetectionConfig: PlaneDetectionConfig.none,
            ),

          // Back button
          if (_cameraActive && !_showingFlipCard && !_showingQuestion)
            Positioned(
              top: 16,
              left: 16,
              child: GestureDetector(
                onTap: () => Navigator.pop(context),
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.arrow_back,
                    color: Colors.white,
                    size: 20,
                  ),
                ),
              ),
            ),

          // Soal Selidik button
          if (_cameraActive && !_showingFlipCard && !_showingQuestion)
            Positioned(
              top: 16,
              right: 16,
              child: GestureDetector(
                onTap: _openSurvey,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black26,
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Text(
                    'Soal Selidik',
                    style: TextStyle(
                      color: _red,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),
            ),

          // Scan instruction
          if (_cameraActive && !_showingFlipCard && !_showingQuestion)
            Positioned(
              bottom: 40,
              left: 24,
              right: 24,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.75),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.white24),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.qr_code_scanner,
                      color: Colors.white,
                      size: 32,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Hala kamera ke papan permainan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Imbas kotak papan untuk dapatkan soalan',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontSize: 12,
                      ),
                    ),
                    if (_showScanTips) ...[
                      const SizedBox(height: 10),
                      Text(
                        'Kotak belum dikesan. Cuba:\n'
                        '• Dekatkan kamera dan pastikan gambar kotak penuh dalam bingkai\n'
                        '• Kurangkan silau atau cahaya pantulan\n'
                        '• Pegang telefon dengan stabil selama 1 saat',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.9),
                          fontSize: 12,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed: _pickSquareManually,
                        icon: const Icon(Icons.touch_app, size: 18),
                        label: const Text('Pilih petak secara manual'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: const BorderSide(color: Colors.white54),
                        ),
                      ),
                    ],
                    if (_questionsAnswered > 0) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Skor: $_score / $_questionsAnswered',
                        style: const TextStyle(
                          color: Colors.amber,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

          if (_cameraActive && !_showingFlipCard && !_showingQuestion)
            const _ViewfinderOverlay(),

          // Frozen frame blur (behind both flip card and question)
          if (!_cameraActive && _frozenFrame != null)
            Positioned.fill(
              child: ImageFiltered(
                imageFilter: ui.ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                child: Image(image: _frozenFrame!, fit: BoxFit.cover),
              ),
            ),

          if (!_cameraActive && _frozenFrame == null)
            Positioned.fill(
              child: Container(color: Colors.black.withOpacity(0.7)),
            ),

          if (_isHandlingDetection && !_showingFlipCard)
            const Center(child: CircularProgressIndicator(color: Colors.white)),

          // 3D Flip card
          if (_showingFlipCard)
            Center(
              child: _FlipPlaceCard(
                flipAnim: _flipAnim,
                imageName: _detectedImageName ?? '',
                placeInfo:
                    _placeInfo[_detectedImageName] ??
                    {'name': 'Tempat Melaka', 'asset': ''},
                onFlipManual: () {
                  if (_flipController.status == AnimationStatus.dismissed) {
                    _flipController.forward();
                  }
                },
                onGoToQuestion: _goToQuestion,
                onScanAgain: _scanAgain,
              ),
            ),

          if (_turnLocked)
            _TurnLockCard(
              lastAnswerCorrect: _answerCorrect == true,
              score: _score,
              total: _questionsAnswered,
              onContinue: _startNextTurn,
              onExit: () => Navigator.pop(context),
            ),

          // Question overlay
          if (_showingQuestion && _currentQuestion != null)
            ScaleTransition(
              scale: _cardScale,
              child: _QuestionOverlay(
                question: _currentQuestion!,
                answerController: _answerController,
                submittedAnswer: _submittedAnswer,
                answerCorrect: _answerCorrect,
                revealedAnswer: _revealedAnswer,
                answered: _answered,
                submitting: _submittingAnswer,
                score: _score,
                total: _questionsAnswered,
                onSubmit: _submitAnswer,
                onDismiss: _dismissQuestion,
              ),
            ),
        ],
      ),
    );
  }

  /// Shown instead of the camera when this device cannot run the AR scanner —
  /// either an emulator, or a phone Google does not support with ARCore.
  Widget _buildUnsupportedPlaceholder(BuildContext context) {
    final needsInstall =
        !_isEmulator && _arSupport == ArSupport.needsArCoreInstall;
    final String body;
    final String badge;
    if (_isEmulator) {
      body =
          'Ciri pengimbas memerlukan kamera peranti fizikal.\n\nSila gunakan telefon sebenar untuk mengimbas papan permainan.';
      badge = '🖥️ Emulator dikesan — Kamera tidak tersedia';
    } else if (needsInstall) {
      body =
          'Telefon ini menyokong AR, tetapi aplikasi "Google Play Services '
          'for AR" belum dipasang atau perlu dikemas kini.\n\n'
          'Pasang aplikasi tersebut, kemudian buka semula pengimbas.';
      badge = '⬇️ Google Play Services for AR diperlukan';
    } else {
      body =
          'Telefon ini tidak menyokong ARCore, teknologi Google yang '
          'diperlukan untuk mengimbas kad papan permainan.\n\n'
          'Anda masih boleh menggunakan Nota, Papan Permainan dan Soal '
          'Selidik seperti biasa.';
      badge = '📵 ARCore tidak disokong pada peranti ini';
    }
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 16, left: 16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: const BoxDecoration(
                      color: Colors.white12,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.arrow_back,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.qr_code_scanner,
                        size: 80,
                        color: Colors.white30,
                      ),
                      const SizedBox(height: 24),
                      const Text(
                        'Pengimbas AR Tidak Disokong',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        body,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 14,
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 32),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white10,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: Text(
                          badge,
                          style: const TextStyle(
                            color: Colors.yellowAccent,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      if (needsInstall) ...[
                        const SizedBox(height: 20),
                        ElevatedButton.icon(
                          onPressed: () => launchUrl(
                            Uri.parse(arCoreStoreUrl),
                            mode: LaunchMode.externalApplication,
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                          ),
                          icon: const Icon(Icons.download, size: 18),
                          label: const Text('Pasang Google Play Services for AR'),
                        ),
                      ],
                    ],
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

// ── 3D Flip Card ─────────────────────────────────────────────────────────────

class _FlipPlaceCard extends StatelessWidget {
  final Animation<double> flipAnim;
  final String imageName;
  final Map<String, String> placeInfo;
  final VoidCallback onFlipManual;
  final VoidCallback onGoToQuestion;
  final VoidCallback onScanAgain;

  const _FlipPlaceCard({
    required this.flipAnim,
    required this.imageName,
    required this.placeInfo,
    required this.onFlipManual,
    required this.onGoToQuestion,
    required this.onScanAgain,
  });

  static const _red = Color(0xFF8B1A1A);

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: flipAnim,
      builder: (context, _) {
        final angle = flipAnim.value;
        final isFront = angle < pi / 2;

        final transform = Matrix4.identity()
          ..setEntry(3, 2, 0.001)
          ..rotateY(angle);

        // Mirror back face so text/image isn't reversed
        final displayTransform = isFront
            ? transform
            : (Matrix4.identity()
                ..setEntry(3, 2, 0.001)
                ..rotateY(angle - pi));

        return GestureDetector(
          onTap: isFront ? onFlipManual : null,
          child: Transform(
            transform: displayTransform,
            alignment: Alignment.center,
            child: isFront ? _buildFront() : _buildBack(),
          ),
        );
      },
    );
  }

  Widget _buildFront() {
    final asset = placeInfo['asset'] ?? '';
    final name = placeInfo['name'] ?? 'Tempat Melaka';

    return Container(
      width: 300,
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.45),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Place image
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: asset.isNotEmpty
                ? Image.asset(
                    asset,
                    width: 300,
                    height: 200,
                    fit: BoxFit.fitHeight,
                  )
                : Container(
                    width: 300,
                    height: 200,
                    color: Colors.grey.shade200,
                    child: const Icon(
                      Icons.image,
                      size: 60,
                      color: Colors.grey,
                    ),
                  ),
          ),
          // Place name
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
            decoration: const BoxDecoration(
              color: _red,
              borderRadius: BorderRadius.vertical(bottom: Radius.circular(20)),
            ),
            child: Column(
              children: [
                Text(
                  name,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Ketik untuk soalan →',
                  style: TextStyle(color: Colors.white60, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBack() {
    final name = placeInfo['name'] ?? 'Tempat Melaka';

    return Container(
      width: 300,
      margin: const EdgeInsets.symmetric(horizontal: 24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_red, Color(0xFF3a0a0a)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.45),
            blurRadius: 30,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.quiz_rounded, color: Colors.amber, size: 52),
          const SizedBox(height: 16),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 18,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Adakah ini gambar yang betul?',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Sahkan sebelum memulakan soalan.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onGoToQuestion,
              icon: const Icon(Icons.arrow_forward_rounded),
              label: const Text(
                'Ya, Mulakan Soalan',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                foregroundColor: Colors.black87,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 4,
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: onScanAgain,
              icon: const Icon(Icons.qr_code_scanner_rounded),
              label: const Text(
                'Bukan, Imbas Semula',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white70),
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Viewfinder ────────────────────────────────────────────────────────────────

class _ViewfinderOverlay extends StatelessWidget {
  const _ViewfinderOverlay();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 220,
        height: 220,
        child: CustomPaint(painter: _BracketPainter()),
      ),
    );
  }
}

class _BracketPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.85)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;
    const len = 28.0;
    final corners = [
      [Offset(0, len), Offset.zero, Offset(len, 0)],
      [
        Offset(size.width - len, 0),
        Offset(size.width, 0),
        Offset(size.width, len),
      ],
      [
        Offset(size.width, size.height - len),
        Offset(size.width, size.height),
        Offset(size.width - len, size.height),
      ],
      [
        Offset(len, size.height),
        Offset(0, size.height),
        Offset(0, size.height - len),
      ],
    ];
    for (final pts in corners) {
      final path = Path()
        ..moveTo(pts[0].dx, pts[0].dy)
        ..lineTo(pts[1].dx, pts[1].dy)
        ..lineTo(pts[2].dx, pts[2].dy);
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

// ── Question overlay ──────────────────────────────────────────────────────────

class _QuestionOverlay extends StatelessWidget {
  final Question question;
  final TextEditingController answerController;
  final String? submittedAnswer;
  final bool? answerCorrect;
  final String? revealedAnswer;
  final bool answered;
  final bool submitting;
  final int score;
  final int total;
  final Future<void> Function(String) onSubmit;
  final VoidCallback onDismiss;

  const _QuestionOverlay({
    required this.question,
    required this.answerController,
    required this.submittedAnswer,
    required this.answerCorrect,
    required this.revealedAnswer,
    required this.answered,
    required this.submitting,
    required this.score,
    required this.total,
    required this.onSubmit,
    required this.onDismiss,
  });

  static const _red = Color(0xFF8B1A1A);

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withOpacity(0.6),
      alignment: Alignment.center,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height - 40,
        ),
        margin: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.4),
              blurRadius: 24,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  vertical: 14,
                  horizontal: 20,
                ),
                decoration: const BoxDecoration(
                  color: _red,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                ),
                child: Row(
                  children: [
                    Text(question.emoji, style: const TextStyle(fontSize: 22)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        question.landmark,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white24,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        topicDisplayName(question.topic),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // Question
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
                child: Column(
                  children: [
                    if (question.imageUrl != null) ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.network(
                          question.imageUrl!,
                          height: 150,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ],
                    Text(
                      question.question,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: Colors.black87,
                        height: 1.4,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),

              if (question.isMultipleChoice)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(children: _buildChoices()),
                )
              else
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    children: [
                      TextField(
                        controller: answerController,
                        enabled: !answered && !submitting,
                        textInputAction: TextInputAction.done,
                        onSubmitted: onSubmit,
                        decoration: InputDecoration(
                          labelText: 'Taip jawapan anda',
                          hintText: 'Contoh: 12, 1/2, x = 4 atau x^2',
                          prefixIcon: const Icon(Icons.edit_outlined),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (!answered)
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: submitting
                                ? null
                                : () => onSubmit(answerController.text),
                            icon: submitting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.send_rounded),
                            label: Text(
                              submitting ? 'Menyemak...' : 'Hantar Jawapan',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _red,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

              if (answered)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    children: [
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: answerCorrect == true
                              ? Colors.green.shade50
                              : Colors.red.shade50,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          answerCorrect == true
                              ? 'Betul! Markah ditambah.'
                              : _wrongAnswerMessage(),
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: answerCorrect == true
                                ? Colors.green.shade700
                                : Colors.red.shade700,
                            fontSize: 13,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: onDismiss,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _red,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                          child: const Text(
                            'Giliran Seterusnya',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else if (question.isMultipleChoice)
                const Padding(
                  padding: EdgeInsets.only(bottom: 16),
                  child: Text(
                    'Pilih jawapan anda',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _wrongAnswerMessage() {
    final answer = revealedAnswer?.trim().isNotEmpty == true
        ? revealedAnswer!.trim()
        : question.correctAnswer;
    return answer.isEmpty ? 'Salah.' : 'Salah. Jawapan: $answer';
  }

  List<Widget> _buildChoices() {
    const letters = ['A', 'B', 'C', 'D', 'E', 'F'];
    final revealed = revealedAnswer?.trim() ?? '';

    return List.generate(question.options.length, (index) {
      final option = question.options[index];
      final isChosen = submittedAnswer == option;
      final isAnswer =
          answered &&
          revealed.isNotEmpty &&
          answersAreEquivalent(option, revealed);

      Color border = Colors.grey.shade300;
      Color background = Colors.white;
      Color badge = _red;
      if (isAnswer) {
        border = Colors.green;
        background = Colors.green.shade50;
        badge = Colors.green.shade700;
      } else if (isChosen) {
        border = Colors.red;
        background = Colors.red.shade50;
        badge = Colors.red.shade700;
      }

      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: answered || submitting ? null : () => onSubmit(option),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: border,
                width: isChosen || isAnswer ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badge,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    index < letters.length ? letters[index] : '${index + 1}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    option,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Colors.black87,
                      height: 1.3,
                    ),
                  ),
                ),
                if (isAnswer)
                  const Icon(Icons.check_circle, color: Colors.green, size: 20)
                else if (isChosen)
                  const Icon(Icons.cancel, color: Colors.red, size: 20),
              ],
            ),
          ),
        ),
      );
    });
  }
}

// ── Giliran seterusnya ────────────────────────────────────────────────────────

/// Shown after every answered question: tells the player how to move and keeps
/// the scanner locked so a square cannot be scanned again until they have.
class _TurnLockCard extends StatelessWidget {
  final bool lastAnswerCorrect;
  final int score;
  final int total;
  final VoidCallback onContinue;
  final VoidCallback onExit;

  const _TurnLockCard({
    required this.lastAnswerCorrect,
    required this.score,
    required this.total,
    required this.onContinue,
    required this.onExit,
  });

  static const _red = Color(0xFF8B1A1A);

  static const _steps = [
    'Baling dadu fizikal, atau tekan butang Dadu di skrin utama.',
    'Gerakkan buah pemain ke hadapan mengikut nombor dadu.',
    'Jika mendarat di petak Matematik, kira operasinya (contoh +12) dan gerak ke petak hasil. Tiada soalan.',
    'Jika mendarat di petak tempat/bangunan, tekan butang di bawah dan imbas petak itu, kemudian jawab soalan.',
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.black.withOpacity(0.6),
      alignment: Alignment.center,
      child: Container(
        margin: const EdgeInsets.all(20),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                lastAnswerCorrect ? 'Betul! +1 markah' : 'Tiada markah kali ini',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  color: lastAnswerCorrect
                      ? Colors.green.shade700
                      : Colors.red.shade700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Skor: $score / $total',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
              ),
              const SizedBox(height: 14),
              const Text(
                'Giliran Seterusnya',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  color: _red,
                ),
              ),
              const SizedBox(height: 12),
              if (!lastAnswerCorrect)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Text(
                    'Jawapan salah: undur buah pemain ke petak sebelum ini.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.red.shade700,
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
              for (var i = 0; i < _steps.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CircleAvatar(
                        radius: 11,
                        backgroundColor: _red,
                        child: Text(
                          '${i + 1}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _steps[i],
                          style: const TextStyle(fontSize: 13.5, height: 1.35),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              ElevatedButton(
                onPressed: onContinue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _red,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text(
                  'Sudah bergerak — Imbas petak',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
              TextButton(onPressed: onExit, child: const Text('Keluar')),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Soal Selidik Screen ───────────────────────────────────────────────────────
