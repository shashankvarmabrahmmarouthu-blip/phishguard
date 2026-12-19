import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import '../theme_controller.dart';
import 'settings_screen.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:ocr_flutter_web/ocr_flutter_web.dart';
import 'profile_screen.dart';

import '../client.dart';

const Color primaryColor = Color(0xFF087E72);
const Color backgroundColor = Color(0xFFF4F7F8);

class HomeScreen extends StatefulWidget {
  final ThemeController themeController;

  const HomeScreen({
    super.key,
    required this.themeController,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _messageController =
      TextEditingController();

  final ImagePicker _picker = ImagePicker();
  final OcrFlutterWeb _ocrPlugin = OcrFlutterWeb();

  Uint8List? _selectedImageBytes;
  String? _selectedImageName;

  bool _isScanning = false;
  bool _isExtractingText = false;

  // CAMERA
  Future<void> _openCamera() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );

      if (image == null) return;

      final bytes = await image.readAsBytes();

      if (!mounted) return;

      setState(() {
        _selectedImageBytes = bytes;
        _selectedImageName = image.name;
      });
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Camera error: $e')),
      );
    }
  }

  // OCR - EXTRACT TEXT FROM IMAGE
  Future<void> _extractTextFromImage() async {
    if (_selectedImageBytes == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please capture an image first'),
        ),
      );
      return;
    }

    setState(() => _isExtractingText = true);

    try {
      final extractedText = await _ocrPlugin.extractText(
        _selectedImageBytes!,
        filename: _selectedImageName ?? 'image.jpg',
        language: 'eng+hin',
      );

      if (!mounted) return;

      setState(() {
        _messageController.text = extractedText;
        _isExtractingText = false;
      });

      if (extractedText.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No readable text found in image'),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Text extracted successfully!'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => _isExtractingText = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('OCR failed: $e')),
      );
    }
  }

  // BACKEND TEST
  Future<void> _testBackend() async {
    try {
      final response = await client.greeting.ping();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(response)),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Backend connection failed: $e')),
      );
    }
  }

  // MESSAGE SCANNER
  
Future<void> _scanMessage() async {
  if (_isScanning) return;

  final message = _messageController.text.trim();

  if (message.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Please enter a message or link'),
      ),
    );
    return;
  }

  if (message.length > 10000) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Message is too long. Please shorten it.'),
      ),
    );
    return;
  }

  setState(() => _isScanning = true);

  try {
    final backendResponse = await client.scan
        .scanMessage(message)
        .timeout(const Duration(seconds: 15));

    final decoded = jsonDecode(backendResponse);

    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Invalid scan response');
    }

    final score = decoded['score'];
    final risk = decoded['risk'];
    final reasons = decoded['reasons'];
    final advice = decoded['advice'];

    if (score is! num ||
        risk is! String ||
        reasons is! List ||
        advice is! String ||
        reasons.any((item) => item is! String)) {
      throw const FormatException('Incomplete scan response');
    }

    final result = {
      'score': score.toInt(),
      'risk': risk,
      'reasons': List<String>.from(reasons),
      'advice': advice,
    };

    if (!mounted) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ScanResultScreen(
          message: message,
          result: result,
        ),
      ),
    );
  } on TimeoutException {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'The scan is taking too long. Please try again.',
        ),
      ),
    );
  } on FormatException {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Unable to read the scan result. Please try again.',
        ),
      ),
    );
  } catch (e, stackTrace) {
    debugPrint('PhishGuard scan error: $e');
    debugPrintStack(stackTrace: stackTrace);

    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Unable to connect to the scanner. Please try again.',
        ),
      ),
    );
  } finally {
    if (mounted) {
      setState(() => _isScanning = false);
    }
  }
}


  @override
  void dispose() {
    _messageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121A21) : const Color(0xFFF7F9F8),
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF18232D) : Colors.white,
        surfaceTintColor: isDark ? const Color(0xFF18232D) : Colors.white,
        elevation: 0,
        toolbarHeight: 72,
        titleSpacing: 28,
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.shield_rounded, color: primaryColor, size: 27),
            const SizedBox(width: 10),
            Text('PhishGuard', style: TextStyle(
              color: isDark ? colors.onSurface : const Color(0xFF18312F),
              fontSize: 21, fontWeight: FontWeight.w700, letterSpacing: -0.4,
            )),
          ],
        ),
        actions: [
          Container(
            margin: const EdgeInsets.only(right: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF203B3A) : const Color(0xFFEAF5F2),
              borderRadius: BorderRadius.circular(30),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              const Icon(Icons.circle, color: Color(0xFF269777), size: 8),
              const SizedBox(width: 7),
              Text('Protection tools', style: TextStyle(
                color: isDark ? const Color(0xFF9AD8CB) : const Color(0xFF28685D),
                fontSize: 12, fontWeight: FontWeight.w600,
              )),
            ]),
          ),
          IconButton(
  tooltip: 'My Account',
  icon: const Icon(
    Icons.account_circle_outlined,
    color: primaryColor,
  ),
  onPressed: () {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ProfileScreen(),
      ),
    );
  },
),
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined, color: primaryColor),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => SettingsScreen(
                    themeController: widget.themeController,
                  ),
                ),
              );
            },
          ),
          IconButton(
            onPressed: _testBackend,
            tooltip: 'Test backend connection',
            icon: const Icon(Icons.cloud_done_outlined, color: primaryColor),
          ),
          const SizedBox(width: 18),
        ],
      ),
      body: LayoutBuilder(builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        final pageWidth = wide ? 1120.0 : 720.0;
        return SingleChildScrollView(
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: pageWidth),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: wide ? 28 : 20, vertical: 34,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (wide)
                      Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
                        Expanded(child: _heroSection()),
                        const SizedBox(width: 35),
                        _trustNote(),
                      ])
                    else
                      _heroSection(),
                    const SizedBox(height: 30),
                    _scannerCard(),
                    const SizedBox(height: 34),
                    Text('What should you look out for?', style: TextStyle(
                      color: colors.onSurface, fontSize: 20,
                      fontWeight: FontWeight.w700, letterSpacing: -0.3,
                    )),
                    const SizedBox(height: 7),
                    Text('Common messages and requests that may put you at risk.',
                      style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13.5)),
                    const SizedBox(height: 16),
                    if (wide)
                      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Expanded(child: _feature(Icons.work_outline, 'Job & recruitment',
                          'Fake offers, recruiter impersonation and registration fees.')),
                        const SizedBox(width: 14),
                        Expanded(child: _feature(Icons.account_balance_wallet_outlined,
                          'Payment & UPI', 'Suspicious payment links and requests.')),
                        const SizedBox(width: 14),
                        Expanded(child: _feature(Icons.account_balance_outlined,
                          'Banking messages', 'Fake KYC alerts and account security threats.')),
                      ])
                    else ...[
                      _feature(Icons.work_outline, 'Job & recruitment',
                        'Fake offers, recruiter impersonation and registration fees.'),
                      _feature(Icons.account_balance_wallet_outlined, 'Payment & UPI',
                        'Suspicious payment links and requests.'),
                      _feature(Icons.account_balance_outlined, 'Banking messages',
                        'Fake KYC alerts and account security threats.'),
                    ],
                    const SizedBox(height: 30),
                    Center(child: Text('PHISHGUARD  •  VERIFY BEFORE YOU TRUST',
                      style: TextStyle(fontSize: 10.5, letterSpacing: 1.1,
                        color: colors.onSurfaceVariant, fontWeight: FontWeight.w600))),
                    const SizedBox(height: 18),
                  ],
                ),
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _heroSection() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).colorScheme;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF203B3A) : const Color(0xFFEAF5F2),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text('A SAFER WAY TO CHECK MESSAGES', style: TextStyle(
          color: isDark ? const Color(0xFF9AD8CB) : const Color(0xFF26796B),
          fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 0.8,
        )),
      ),
      const SizedBox(height: 15),
      Text('Pause. Check.\nThen trust.', style: TextStyle(
        fontSize: 38, height: 1.12, fontWeight: FontWeight.w700,
        letterSpacing: -1.2, color: colors.onSurface,
      )),
      const SizedBox(height: 12),
      Text('Check suspicious job offers, payment requests and banking messages before you act.',
        style: TextStyle(fontSize: 15, height: 1.55, color: colors.onSurfaceVariant)),
    ]);
  }

  Widget _trustNote() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: 220, padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B3436) : const Color(0xFFEAF5F2),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isDark ? const Color(0xFF31545A) : const Color(0xFFD7EAE4)),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Icon(Icons.verified_user_outlined, color: primaryColor, size: 30),
        const SizedBox(height: 12),
        Text('Think before you click', style: TextStyle(
          color: colors.onSurface, fontWeight: FontWeight.w700, fontSize: 15)),
        const SizedBox(height: 5),
        Text('Look for warning signs and take a moment to verify the source.',
          style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12.5, height: 1.45)),
      ]),
    );
  }

  Widget _scannerCard() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity, padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B2732) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: isDark ? const Color(0xFF30404D) : const Color(0xFFE3EAE7)),
        boxShadow: const [BoxShadow(color: Color(0x0A19332F), blurRadius: 18, offset: Offset(0, 5))],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(padding: const EdgeInsets.all(9), decoration: BoxDecoration(
            color: isDark ? const Color(0xFF203B3A) : const Color(0xFFEAF5F2),
            borderRadius: BorderRadius.circular(11)),
            child: const Icon(Icons.manage_search, color: primaryColor, size: 22)),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Check a message', style: TextStyle(fontSize: 17,
              fontWeight: FontWeight.w700, color: colors.onSurface)),
            const SizedBox(height: 3),
            Text('Paste the text below or use your camera.', style: TextStyle(
              color: colors.onSurfaceVariant, fontSize: 12.5)),
          ])),
        ]),
        const SizedBox(height: 18),
        TextField(
          controller: _messageController, maxLines: 5, minLines: 4,
          decoration: InputDecoration(
            hintText: 'Paste a message, job offer, SMS or payment link...',
            hintStyle: TextStyle(color: colors.onSurfaceVariant, fontSize: 14),
            filled: true,
            fillColor: isDark ? const Color(0xFF121C25) : const Color(0xFFF8FAF9),
            contentPadding: const EdgeInsets.all(16),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: isDark ? const Color(0xFF354653) : const Color(0xFFE5EBE8))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: primaryColor, width: 1.4)),
          ),
        ),
        const SizedBox(height: 15),
        Wrap(spacing: 10, runSpacing: 10, children: [
          SizedBox(width: 190, child: ElevatedButton.icon(
            onPressed: _isScanning ? null : _scanMessage,
            icon: _isScanning ? const SizedBox(width: 16, height: 16,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
              : const Icon(Icons.shield_outlined, size: 18),
            label: Text(_isScanning ? 'Checking...' : 'Check message'),
            style: ElevatedButton.styleFrom(backgroundColor: primaryColor,
              foregroundColor: Colors.white, elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
          )),
          OutlinedButton.icon(
            onPressed: _isExtractingText ? null : _openCamera,
            icon: const Icon(Icons.camera_alt_outlined, size: 18),
            label: const Text('Use camera'),
            style: OutlinedButton.styleFrom(foregroundColor: isDark ? const Color(0xFF73D2C0) : primaryColor,
              padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 15),
              side: BorderSide(color: isDark ? const Color(0xFF426D68) : const Color(0xFFB8D7CF)),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
          ),
        ]),
        if (_selectedImageBytes != null) ...[
          const SizedBox(height: 18),
          ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.memory(
            _selectedImageBytes!, width: double.infinity, height: 200, fit: BoxFit.contain)),
          const SizedBox(height: 8),
          Text('Selected image: ${_selectedImageName ?? "Image"}',
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12.5)),
          const SizedBox(height: 10),
          Wrap(spacing: 8, children: [
            ElevatedButton.icon(
              onPressed: _isExtractingText ? null : _extractTextFromImage,
              icon: _isExtractingText ? const SizedBox(width: 16, height: 16,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                : const Icon(Icons.text_snippet_outlined, size: 18),
              label: Text(_isExtractingText ? 'Extracting...' : 'Extract text'),
              style: ElevatedButton.styleFrom(backgroundColor: isDark ? const Color(0xFF24564F) : const Color(0xFF31534B),
                foregroundColor: Colors.white, elevation: 0),
            ),
            TextButton.icon(onPressed: () => setState(() {
              _selectedImageBytes = null; _selectedImageName = null;
            }), icon: const Icon(Icons.close), label: const Text('Remove image')),
          ]),
        ],
      ]),
    );
  }

  Widget _feature(IconData icon, String title, String description) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B2732) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? const Color(0xFF30404D) : const Color(0xFFE3EAE7))),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(
          color: isDark ? const Color(0xFF203B3A) : const Color(0xFFEAF5F2),
          borderRadius: BorderRadius.circular(10)),
          child: Icon(icon, color: primaryColor, size: 21)),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.w700,
            fontSize: 14, color: colors.onSurface)),
          const SizedBox(height: 5),
          Text(description, style: TextStyle(fontSize: 12.5,
            height: 1.45, color: colors.onSurfaceVariant)),
        ])),
      ]),
    );
  }
}

// ------------------------------------------
// SCAN RESULT SCREEN
// ------------------------------------------

class ScanResultScreen extends StatelessWidget {
  final String message;
  final Map<String, dynamic> result;

  const ScanResultScreen({
    super.key,
    required this.message,
    required this.result,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final colors = Theme.of(context).colorScheme;
    final score = result['score'] as int;
    final reasons = result['reasons'] as List<String>;
    final risk = result['risk'] as String;
    final advice = result['advice'] as String;

    final isHighRisk = score >= 5;
    final isSuspicious = score >= 2;

    final color = isHighRisk
        ? Colors.red.shade700
        : isSuspicious
            ? Colors.orange.shade800
            : Colors.blueGrey;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF121A21) : backgroundColor,
      appBar: AppBar(
        backgroundColor: isDark ? const Color(0xFF18232D) : backgroundColor,
        elevation: 0,
        title: const Text(
          'Security Analysis',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.07),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: color.withOpacity(0.25),
                  ),
                ),
                child: Column(
                  children: [
                    Icon(
                      isHighRisk
                          ? Icons.gpp_bad_rounded
                          : isSuspicious
                              ? Icons.warning_amber_rounded
                              : Icons.shield_outlined,
                      color: color,
                      size: 52,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      risk,
                      textAlign: TextAlign.center,
                      softWrap: true,
                      style: TextStyle(
                        fontSize: 23,
                        height: 1.3,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Indicator score',
                      style: TextStyle(
                        color: colors.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$score',
                      style: TextStyle(
                        fontSize: 38,
                        fontWeight: FontWeight.bold,
                        color: color,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 28),

              Text(
                'Why was it flagged?',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),

              const SizedBox(height: 14),

              ...reasons.asMap().entries.map((entry) {
                final index = entry.key;
                final reason = entry.value;

                return Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF1B2732) : Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isDark ? const Color(0xFF30404D) : Colors.black12,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 30,
                        height: 30,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          '${index + 1}',
                          style: TextStyle(
                            color: color,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 13),
                      Expanded(
                        child: Text(
                          reason,
                          softWrap: true,
                          style: TextStyle(
                            fontSize: 14,
                            height: 1.6,
                            color: colors.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }),

              const SizedBox(height: 15),

              Text(
                'Recommended action',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),

              const SizedBox(height: 12),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1B3436) : const Color(0xFFE8F5F1),
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: primaryColor.withOpacity(0.2),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      color: primaryColor,
                      size: 25,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        advice,
                        softWrap: true,
                        style: TextStyle(
                          fontSize: 14,
                          height: 1.6,
                          color: isDark ? const Color(0xFFB5DED5) : const Color(0xFF214B43),
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              Text(
                'Submitted message',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: colors.onSurface,
                ),
              ),

              const SizedBox(height: 12),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xFF1B2732) : Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: isDark ? const Color(0xFF30404D) : Colors.black12,
                  ),
                ),
                child: SelectableText(
                  message,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.6,
                    color: colors.onSurface,
                  ),
                ),
              ),

              const SizedBox(height: 25),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Scan Another Message'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      vertical: 17,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}
