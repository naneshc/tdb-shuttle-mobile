import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../../../app/shuttle_theme.dart';
import '../../../../gen_l10n/app_localizations.dart';

class SplashPage extends StatelessWidget {
  const SplashPage({
    super.key,
    required this.onGetStarted,
    required this.onLanguageChanged,
  });

  final VoidCallback onGetStarted;
  final ValueChanged<String> onLanguageChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: const Color(0xFF050914),
      body: Container(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0.0, -0.15),
            radius: 1.05,
            colors: [
              Color(0xFF152847),
              Color(0xFF091224),
              Color(0xFF04070F),
            ],
            stops: [0.0, 0.55, 1.0],
          ),
        ),
        child: SafeArea(
          child: CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.14),
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.directions_bus_filled_rounded,
                                  color: ShuttleColors.mint,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  l10n.pilgrimShuttle,
                                  style: Theme.of(context).textTheme.labelLarge
                                      ?.copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          PopupMenuButton<String>(
                            tooltip: l10n.language,
                            initialValue: Localizations.localeOf(
                              context,
                            ).languageCode,
                            onSelected: onLanguageChanged,
                            iconColor: Colors.white,
                            itemBuilder: (context) => [
                              PopupMenuItem(
                                value: 'en',
                                child: Text(l10n.english),
                              ),
                              PopupMenuItem(
                                value: 'ml',
                                child: Text(l10n.malayalam),
                              ),
                            ],
                            icon: const Icon(Icons.language),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minHeight: 190,
                              maxHeight: 300,
                              maxWidth: 360,
                            ),
                            child: const SizedBox.expand(
                              child: CustomPaint(
                                painter: _SplashCoachPainter(),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Semantics(
                        header: true,
                        child: Text(
                          l10n.splashHeadline,
                          style: Theme.of(context).textTheme.headlineMedium
                              ?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                height: 1.15,
                                letterSpacing: -0.4,
                              ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.splashSubtitle,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.72),
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 26),
                      _GetStartedPill(
                        label: l10n.getStarted,
                        onActivated: onGetStarted,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GetStartedPill extends StatelessWidget {
  const _GetStartedPill({required this.label, required this.onActivated});

  final String label;
  final VoidCallback onActivated;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    onTap: onActivated,
    child: GestureDetector(
      onHorizontalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0) > 120) {
          onActivated();
        }
      },
      child: Material(
        color: const Color(0xFFF21329),
        borderRadius: BorderRadius.circular(36),
        elevation: 8,
        shadowColor: const Color(0xFFF21329).withValues(alpha: 0.45),
        child: InkWell(
          key: const ValueKey('splash-get-started'),
          onTap: onActivated,
          borderRadius: BorderRadius.circular(36),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 60),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              child: Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.arrow_forward_rounded,
                      color: Color(0xFFF21329),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Padding(
                    padding: const EdgeInsets.only(right: 12),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: Colors.white.withValues(alpha: 0.55),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: Colors.white.withValues(alpha: 0.78),
                        ),
                        const Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _SplashCoachPainter extends CustomPainter {
  const _SplashCoachPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final scale = math.min(w / 320, h / 240);
    final ox = (w - 320 * scale) / 2;
    final oy = (h - 240 * scale) / 2;

    canvas.save();
    canvas.translate(ox, oy);
    canvas.scale(scale, scale);

    // Subtle warm studio floor reflection
    final floorGlow = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0x55FFB15E), Color(0x22233E68), Color(0x00050914)],
        stops: [0.0, 0.5, 1.0],
      ).createShader(const Rect.fromLTWH(26, 174, 240, 54));
    canvas.drawOval(const Rect.fromLTWH(26, 176, 240, 48), floorGlow);

    // Ground shadow beneath chassis and wheels
    final shadowPaint = Paint()
      ..color = const Color(0xCC020409)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8);
    canvas.drawOval(const Rect.fromLTWH(44, 186, 224, 24), shadowPaint);

    // Right side body shell (three-quarter rear perspective)
    final sideBody = Path()
      ..moveTo(166, 36)
      ..lineTo(278, 52)
      ..quadraticBezierTo(294, 55, 294, 72)
      ..lineTo(290, 166)
      ..lineTo(166, 192)
      ..close();
    canvas.drawPath(
      sideBody,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFCFD8E6), Color(0xFF7D8B9F), Color(0xFF424E63)],
        ).createShader(const Rect.fromLTWH(166, 36, 128, 156)),
    );

    // Side dark glass band
    final sideGlass = Path()
      ..moveTo(174, 54)
      ..lineTo(286, 66)
      ..lineTo(285, 114)
      ..lineTo(174, 110)
      ..close();
    canvas.drawPath(
      sideGlass,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0A1222), Color(0xFF1F324E), Color(0xFF080D18)],
        ).createShader(const Rect.fromLTWH(174, 54, 112, 60)),
    );

    // Side window mullions
    final mullionPaint = Paint()
      ..color = const Color(0xFF4F5D73)
      ..strokeWidth = 2;
    for (final x in [204.0, 234.0, 262.0]) {
      canvas.drawLine(Offset(x, 57), Offset(x - 1, 112), mullionPaint);
    }

    // Side silver belt molding
    final beltPath = Path()
      ..moveTo(166, 112)
      ..lineTo(288, 116)
      ..lineTo(288, 124)
      ..lineTo(166, 122)
      ..close();
    canvas.drawPath(beltPath, Paint()..color = const Color(0xFFE7EEF7));

    // Wheel arch + rear/mid wheel
    canvas.drawOval(
      const Rect.fromLTWH(196, 150, 38, 42),
      Paint()..color = const Color(0xFF0A0F1A),
    );
    canvas.drawOval(
      const Rect.fromLTWH(201, 155, 28, 32),
      Paint()..color = const Color(0xFF1D2638),
    );
    canvas.drawOval(
      const Rect.fromLTWH(208, 163, 14, 16),
      Paint()..color = const Color(0xFFB7C4D6),
    );

    // Front face shell
    final frontBody = Path()
      ..moveTo(54, 42)
      ..quadraticBezierTo(110, 30, 168, 36)
      ..quadraticBezierTo(176, 38, 178, 52)
      ..lineTo(174, 184)
      ..quadraticBezierTo(172, 196, 154, 198)
      ..lineTo(54, 196)
      ..quadraticBezierTo(38, 194, 38, 178)
      ..lineTo(42, 56)
      ..quadraticBezierTo(44, 44, 54, 42)
      ..close();
    canvas.drawPath(
      frontBody,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFF6F9FD), Color(0xFFD0DBE9), Color(0xFF93A1B5)],
        ).createShader(const Rect.fromLTWH(38, 30, 140, 168)),
    );

    // Roof rim highlight
    canvas.drawArc(
      const Rect.fromLTWH(46, 33, 126, 20),
      math.pi,
      math.pi,
      false,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2,
    );

    // Panoramic front windshield
    final windshield = Path()
      ..moveTo(52, 50)
      ..quadraticBezierTo(110, 42, 166, 48)
      ..lineTo(164, 124)
      ..quadraticBezierTo(106, 128, 46, 122)
      ..close();
    canvas.drawPath(
      windshield,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0A1221), Color(0xFF28436B), Color(0xFF0B1424)],
        ).createShader(const Rect.fromLTWH(46, 42, 120, 86)),
    );

    // Windshield glass sheen
    final sheen = Path()
      ..moveTo(58, 54)
      ..lineTo(96, 50)
      ..lineTo(74, 118)
      ..lineTo(50, 116)
      ..close();
    canvas.drawPath(
      sheen,
      Paint()..color = Colors.white.withValues(alpha: 0.14),
    );

    // Subtle interior seats silhouette
    final seatPaint = Paint()..color = const Color(0xFF080E19);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(64, 86, 22, 26),
        const Radius.circular(6),
      ),
      seatPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(116, 86, 22, 26),
        const Radius.circular(6),
      ),
      seatPaint,
    );

    // Front grille panel
    final grille = Path()
      ..moveTo(52, 134)
      ..quadraticBezierTo(104, 138, 156, 134)
      ..lineTo(152, 166)
      ..quadraticBezierTo(104, 170, 56, 166)
      ..close();
    canvas.drawPath(grille, Paint()..color = const Color(0xFF101829));

    final slatPaint = Paint()
      ..color = const Color(0xFF4C5B73)
      ..strokeWidth = 2;
    for (final y in [142.0, 150.0, 158.0]) {
      canvas.drawLine(Offset(60, y), Offset(148, y), slatPaint);
    }

    // Mint shuttle accent bar above grille
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(84, 127, 40, 4),
        const Radius.circular(2),
      ),
      Paint()..color = ShuttleColors.mint,
    );

    // Glowing LED headlights
    final leftHeadlight = Path()
      ..moveTo(42, 156)
      ..lineTo(66, 168)
      ..lineTo(54, 184)
      ..lineTo(42, 176)
      ..close();
    final rightHeadlight = Path()
      ..moveTo(170, 156)
      ..lineTo(144, 168)
      ..lineTo(156, 184)
      ..lineTo(170, 176)
      ..close();

    final lampFill = Paint()..color = const Color(0xFF141C2B);
    canvas.drawPath(leftHeadlight, lampFill);
    canvas.drawPath(rightHeadlight, lampFill);

    final ledGlow = Paint()
      ..color = const Color(0xFFFFC978)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(leftHeadlight, ledGlow);
    canvas.drawPath(rightHeadlight, ledGlow);

    // Side mirrors
    final mirrorPaint = Paint()
      ..color = const Color(0xFFDCE4F0)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    canvas.drawPath(
      Path()
        ..moveTo(44, 72)
        ..lineTo(24, 74)
        ..lineTo(24, 100),
      mirrorPaint,
    );
    canvas.drawPath(
      Path()
        ..moveTo(170, 68)
        ..lineTo(192, 66)
        ..lineTo(192, 96),
      mirrorPaint,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
