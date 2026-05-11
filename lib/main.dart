import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'classifier.dart';

List<CameraDescription> cameras = [];

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  cameras = await availableCameras();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hand Classifier',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF7C4DFF)),
        useMaterial3: true,
      ),
      home: ClassifierPage(cameras: cameras),
    );
  }
}

class ClassifierPage extends StatefulWidget {
  final List<CameraDescription> cameras;
  const ClassifierPage({super.key, required this.cameras});

  @override
  State<ClassifierPage> createState() => _ClassifierPageState();
}

class _ClassifierPageState extends State<ClassifierPage>
    with SingleTickerProviderStateMixin {
  late CameraController _cameraController;
  late Classifier _classifier;
  late AnimationController _animController;
  late Animation<double> _scaleAnim;

  bool _isProcessing = false;
  bool _cameraReady = false;
  String _result = '-';
  double _confidence = 0.0;
  Map<String, double> _allProbs = {};

  String get _emoji {
    switch (_result.toLowerCase()) {
      case 'batu':      return '✊🏻';
      case 'gunting':   return '✌🏻';
      case 'kertas':    return '🤚';
      case 'fuck':      return '🖕';
      case 'sarangheo': return '🫰';
      default:          return '🤙🏻';
    }
  }

  Color get _resultColor {
    switch (_result.toLowerCase()) {
      case 'batu':      return const Color(0xFF78909C);
      case 'gunting':   return const Color(0xFFEF5350);
      case 'kertas':    return const Color(0xFF26A69A);
      case 'fuck':      return const Color(0xFFFF7043);
      case 'sarangheo': return const Color(0xFFEC407A);
      default:          return const Color(0xFF7C4DFF);
    }
  }

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _scaleAnim = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.elasticOut),
    );
    _initCamera();
    _initClassifier();
  }

  Future<void> _initCamera() async {
    _cameraController = CameraController(
      widget.cameras[0],
      ResolutionPreset.medium,
      enableAudio: false,
    );
    await _cameraController.initialize();
    if (mounted) setState(() => _cameraReady = true);
  }

  Future<void> _initClassifier() async {
    _classifier = Classifier();
    await _classifier.loadModel();
  }

  Future<void> _captureAndClassify() async {
    if (_isProcessing || !_cameraReady) return;
    setState(() => _isProcessing = true);
    try {
      final image = await _cameraController.takePicture();
      final result = await _classifier.classifyImage(image.path);
      setState(() {
        _result = result['label'] ?? '-';
        _confidence = result['confidence'] ?? 0.0;
        _allProbs = Map<String, double>.from(result['all_probabilities'] ?? {});
      });
      _animController.forward(from: 0);
    } catch (e) {
      setState(() => _result = 'Error');
    } finally {
      setState(() => _isProcessing = false);
    }
  }

  @override
  void dispose() {
    _cameraController.dispose();
    _classifier.dispose();
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F1A),
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildCameraPreview(),
            const SizedBox(height: 12),
            _buildResultCard(),
            const SizedBox(height: 12),
            if (_allProbs.isNotEmpty) _buildProbBars(),
            const SizedBox(height: 12),
            _buildDetectButton(),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF7C4DFF), Color(0xFF448AFF)],
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.auto_awesome_rounded,
                    color: Colors.white, size: 22),
              ),
              const SizedBox(width: 12),
              const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Hand Classifier',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5)),
                  Text('Powered by TFLite AI',
                      style: TextStyle(color: Color(0xFF7C4DFF), fontSize: 11)),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF1E1E2E),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFF7C4DFF), width: 1),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.circle, color: Color(0xFF69FF47), size: 8),
                    SizedBox(width: 5),
                    Text('LIVE',
                        style: TextStyle(
                            color: Color(0xFF69FF47),
                            fontSize: 11,
                            fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 10),

          // ── Card NIM & Nama ──
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF1E1E2E),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                  color: const Color(0xFF7C4DFF).withOpacity(0.3), width: 1),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF7C4DFF).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.person_rounded,
                      color: Color(0xFF7C4DFF), size: 18),
                ),
                const SizedBox(width: 12),
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Nugi Armas Nur Rizky',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'NIM: 230900041',
                      style: TextStyle(
                          color: Color(0xFF7C4DFF),
                          fontSize: 11),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraPreview() {
    return Expanded(
      flex: 5,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _cameraReady
                  ? CameraPreview(_cameraController)
                  : Container(
                color: const Color(0xFF1E1E2E),
                child: const Center(
                  child: CircularProgressIndicator(
                      color: Color(0xFF7C4DFF)),
                ),
              ),
              Positioned(
                bottom: 0, left: 0, right: 0,
                child: Container(
                  height: 80,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [
                        const Color(0xFF0F0F1A).withOpacity(0.8),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                child: CustomPaint(painter: CornerPainter()),
              ),
              const Positioned(
                bottom: 12,
                left: 0, right: 0,
                child: Center(
                  child: Text('Arahkan ke tangan Anda',
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          letterSpacing: 0.5)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultCard() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: AnimatedBuilder(
        animation: _scaleAnim,
        builder: (context, child) => Transform.scale(
          scale: _result == '-' ? 1.0 : _scaleAnim.value,
          child: child,
        ),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
          decoration: BoxDecoration(
            color: const Color(0xFF1E1E2E),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: _resultColor.withOpacity(0.5), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: _resultColor.withOpacity(0.15),
                blurRadius: 20,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: _resultColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Center(
                  child: Text(_emoji, style: const TextStyle(fontSize: 30)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _result == '-' ? 'Belum Dideteksi' : _result.toUpperCase(),
                      style: TextStyle(
                        color: _result == '-' ? Colors.white38 : _resultColor,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _confidence,
                        backgroundColor: Colors.white.withOpacity(0.08),
                        valueColor: AlwaysStoppedAnimation<Color>(_resultColor),
                        minHeight: 6,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${(_confidence * 100).toStringAsFixed(1)}% keyakinan',
                      style: const TextStyle(
                          color: Colors.white38, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildProbBars() {
    final labelColors = {
      'gunting':   const Color(0xFFEF5350),
      'batu':      const Color(0xFF78909C),
      'kertas':    const Color(0xFF26A69A),
      'fuck':      const Color(0xFFFF7043),
      'sarangheo': const Color(0xFFEC407A),
    };

    final labelEmojis = {
      'gunting':   '✌🏻',
      'batu':      '✊🏻',
      'kertas':    '🤚',
      'fuck':      '🖕',
      'sarangheo': '🫰',
    };

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF1E1E2E),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Semua Probabilitas',
                style: TextStyle(
                    color: Colors.white54,
                    fontSize: 12,
                    letterSpacing: 0.5)),
            const SizedBox(height: 10),
            ..._allProbs.entries.map((e) {
              final color = labelColors[e.key.toLowerCase()] ??
                  const Color(0xFF7C4DFF);
              final emoji = labelEmojis[e.key.toLowerCase()] ?? '❓';
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Text(emoji, style: const TextStyle(fontSize: 14)),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 70,
                      child: Text(e.key,
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12)),
                    ),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: e.value,
                          backgroundColor: Colors.white.withOpacity(0.06),
                          valueColor: AlwaysStoppedAnimation<Color>(color),
                          minHeight: 8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 40,
                      child: Text(
                        '${(e.value * 100).toStringAsFixed(0)}%',
                        style: TextStyle(color: color, fontSize: 12),
                        textAlign: TextAlign.right,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _buildDetectButton() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton(
          onPressed: _isProcessing ? null : _captureAndClassify,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16)),
            padding: EdgeInsets.zero,
          ),
          child: Ink(
            decoration: BoxDecoration(
              gradient: _isProcessing
                  ? null
                  : const LinearGradient(
                colors: [Color(0xFF7C4DFF), Color(0xFF448AFF)],
              ),
              color: _isProcessing ? const Color(0xFF1E1E2E) : null,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Container(
              alignment: Alignment.center,
              child: _isProcessing
                  ? const SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                    color: Color(0xFF7C4DFF), strokeWidth: 2.5),
              )
                  : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.camera_alt_rounded,
                      color: Colors.white, size: 22),
                  SizedBox(width: 10),
                  Text('Deteksi Sekarang',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CornerPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF7C4DFF)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const len = 30.0;
    const r = 14.0;

    canvas.drawPath(Path()
      ..moveTo(r, 0)..lineTo(r + len, 0)
      ..moveTo(0, r)..lineTo(0, r + len)
      ..moveTo(r, 0)..arcToPoint(Offset(0, r),
          radius: const Radius.circular(r), clockwise: false), paint);
    canvas.drawPath(Path()
      ..moveTo(size.width - r - len, 0)..lineTo(size.width - r, 0)
      ..moveTo(size.width, r)..lineTo(size.width, r + len)
      ..moveTo(size.width - r, 0)..arcToPoint(Offset(size.width, r),
          radius: const Radius.circular(r), clockwise: true), paint);
    canvas.drawPath(Path()
      ..moveTo(0, size.height - r - len)..lineTo(0, size.height - r)
      ..moveTo(r, size.height)..lineTo(r + len, size.height)
      ..moveTo(0, size.height - r)..arcToPoint(Offset(r, size.height),
          radius: const Radius.circular(r), clockwise: true), paint);
    canvas.drawPath(Path()
      ..moveTo(size.width, size.height - r - len)
      ..lineTo(size.width, size.height - r)
      ..moveTo(size.width - r, size.height)
      ..lineTo(size.width - r - len, size.height)
      ..moveTo(size.width, size.height - r)
      ..arcToPoint(Offset(size.width - r, size.height),
          radius: const Radius.circular(r), clockwise: false), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}