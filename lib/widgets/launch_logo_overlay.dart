import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:http/http.dart' as http;
import '../constants.dart';
import '../l10n/generated/app_localizations.dart';
import '../models/user.dart';
import '../services/cache_service.dart';

/// Plays a 6.0-second organization-aware launch choreography once on cold start:
/// 1. Center Stage & Brand Hold (0.00s - 2.60s): 140x140 org logo + ambient ring + org name
/// 2. Hero Flight to Top-Left (2.60s - 5.20s): smooth bezier glide into GreetingHeader's avatar
/// 3. Seamless handoff to the live dashboard (5.20s - 6.00s)
class LaunchLogoOverlay extends StatefulWidget {
  final UserProfile? user;
  final Widget child;

  /// Shared key attached to GreetingHeader's CircleAvatar while the launch
  /// animation is active so the hero logo lands at the exact pixel position.
  static final GlobalKey targetKey = GlobalKey();
  static bool isActive = false;

  /// Cache key prefix for storing the org logo bytes locally so cold-start
  /// animations render the logo on frame 1 without waiting on the network.
  static String logoCacheKey(String url) => 'org_logo_b64_$url';

  const LaunchLogoOverlay({
    super.key,
    required this.user,
    required this.child,
  });

  @override
  State<LaunchLogoOverlay> createState() => _LaunchLogoOverlayState();
}

class _LaunchLogoOverlayState extends State<LaunchLogoOverlay> with TickerProviderStateMixin {
  static const Duration _totalDuration = Duration(milliseconds: 6000);

  late final AnimationController _controller;
  late final AnimationController _ringController;

  bool _shouldShow = false;
  bool _finished = false;
  Rect? _targetRect;
  Uint8List? _logoBytes;
  String? _loadedUrl;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: _totalDuration);
    _ringController = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400));

    if (widget.user != null) {
      _shouldShow = true;
      LaunchLogoOverlay.isActive = true;
      _loadCachedBytes(widget.user!.orgLogoUrl);
      _ringController.repeat();
      WidgetsBinding.instance.addPostFrameCallback((_) => _prepareAndStart());
    }
  }

  @override
  void didUpdateWidget(covariant LaunchLogoOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newUrl = widget.user?.orgLogoUrl;
    if (newUrl != null && newUrl.isNotEmpty && newUrl != _loadedUrl) {
      _loadCachedBytes(newUrl);
      if (_logoBytes == null && _shouldShow && !_finished) {
        _fetchAndCacheLogo(newUrl);
      }
    }
  }

  void _loadCachedBytes(String? url) {
    if (url == null || url.isEmpty) {
      _logoBytes = null;
      _loadedUrl = null;
      return;
    }
    _loadedUrl = url;
    final cached = CacheService.getJson(LaunchLogoOverlay.logoCacheKey(url));
    if (cached is String && cached.isNotEmpty) {
      try {
        _logoBytes = base64Decode(cached);
        return;
      } catch (_) {}
    }
    _logoBytes = null;
  }

  Future<void> _fetchAndCacheLogo(String url) async {
    try {
      final res = await http.get(Uri.parse(url)).timeout(const Duration(milliseconds: 1800));
      if (res.statusCode == 200 && res.bodyBytes.isNotEmpty) {
        await CacheService.setJson(
          LaunchLogoOverlay.logoCacheKey(url),
          base64Encode(res.bodyBytes),
        );
        if (mounted) {
          setState(() {
            _logoBytes = res.bodyBytes;
            _loadedUrl = url;
          });
        }
      }
    } catch (_) {
      // Offline or slow network — fall back gracefully to monogram/network
    }
  }

  Future<void> _prepareAndStart() async {
    if (!mounted) return;
    final ctx = LaunchLogoOverlay.targetKey.currentContext;
    final box = ctx?.findRenderObject() as RenderBox?;
    if (box != null && box.hasSize) {
      final topLeft = box.localToGlobal(Offset.zero);
      _targetRect = topLeft & box.size;
    }

    // If the user has an org logo URL that isn't cached yet, fetch & decode it
    // before starting the 6s timeline so the logo never appears blank for 3-4s.
    final url = widget.user?.orgLogoUrl;
    if (url != null && url.isNotEmpty && _logoBytes == null) {
      await _fetchAndCacheLogo(url);
    }
    if (mounted && _logoBytes != null) {
      await precacheImage(MemoryImage(_logoBytes!), context).catchError((_) {});
    }
    if (mounted && url != null && url.isNotEmpty) {
      // Warm Flutter's NetworkImage cache too so GreetingHeader hands off with zero flicker.
      precacheImage(NetworkImage(url), context).catchError((_) {});
    }
    if (!mounted) return;

    _controller.addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted) {
        setState(() {
          _finished = true;
          LaunchLogoOverlay.isActive = false;
        });
        _ringController.stop();
      }
    });
    _controller.forward();
  }

  @override
  void dispose() {
    LaunchLogoOverlay.isActive = false;
    _controller.dispose();
    _ringController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_shouldShow || _finished) {
      return widget.child;
    }

    final user = widget.user!;
    final orgName = (user.orgName != null && user.orgName!.isNotEmpty)
        ? user.orgName!
        : 'Avyam Edu';
    final logoUrl = user.orgLogoUrl;
    final hasLogo = logoUrl != null && logoUrl.isNotEmpty;
    final initial = user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : 'E';

    return Stack(
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            ignoring: _controller.value > 0.65,
            child: AnimatedBuilder(
              animation: Listenable.merge([_controller, _ringController]),
              builder: (context, _) {
                final t = _controller.value; // 0.0 -> 1.0 over 6000ms
                final size = MediaQuery.sizeOf(context);

                const double startSize = 140.0;
                final Rect fallbackEnd = Rect.fromLTWH(16, MediaQuery.paddingOf(context).top + 12, 48, 48);
                final Rect endRect = _targetRect ?? fallbackEnd;

                final double startLeft = (size.width - startSize) / 2;
                final double startTop = (size.height - startSize) / 2 - 26;

                // Phase 1: 0.00 -> 0.433 (0ms - 2600ms)
                // Phase 2: 0.433 -> 0.867 (2600ms - 5200ms)
                // Phase 3: 0.867 -> 1.000 (5200ms - 6000ms)
                final double revealT = (t / 0.15).clamp(0.0, 1.0);
                final double revealScale = 0.65 + 0.35 * Curves.easeOutBack.transform(revealT);
                final double revealOpacity = (t / 0.10).clamp(0.0, 1.0);

                final double labelInT = ((t - 0.047) / 0.117).clamp(0.0, 1.0);
                final double labelOutT = ((t - 0.433) / 0.083).clamp(0.0, 1.0);
                final double labelOpacity =
                    (Curves.easeOut.transform(labelInT) * (1.0 - Curves.easeIn.transform(labelOutT))).clamp(0.0, 1.0);
                final double labelDy = 10.0 * (1.0 - const Cubic(0.22, 1.0, 0.36, 1.0).transform(labelInT));

                final double flightRaw = ((t - 0.433) / 0.434).clamp(0.0, 1.0);
                final double flightT = const Cubic(0.22, 1.0, 0.36, 1.0).transform(flightRaw);

                final double backdropFadeRaw = ((t - 0.517) / 0.30).clamp(0.0, 1.0);
                final double backdropOpacity = 1.0 - Curves.easeOut.transform(backdropFadeRaw);

                final double handoffFadeRaw = ((t - 0.89) / 0.11).clamp(0.0, 1.0);
                final double logoOverlayOpacity = (revealOpacity * (1.0 - handoffFadeRaw)).clamp(0.0, 1.0);

                final double currentSize = startSize + (endRect.width - startSize) * flightT;
                final double currentLeft = startLeft + (endRect.left - startLeft) * flightT;
                final double currentTop = startTop + (endRect.top - startTop) * flightT;
                final double currentScale = flightT > 0 ? 1.0 : revealScale;
                final double ringAlpha = ((1.0 - flightRaw * 2.2) * revealOpacity).clamp(0.0, 1.0);

                Widget logoContent;
                if (_logoBytes != null) {
                  logoContent = Image.memory(
                    _logoBytes!,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                    errorBuilder: (_, __, ___) => _MonogramBadge(initial: initial, size: currentSize),
                  );
                } else if (hasLogo) {
                  logoContent = Image.network(
                    logoUrl,
                    fit: BoxFit.cover,
                    loadingBuilder: (context, child, loadingProgress) {
                      if (loadingProgress == null) return child;
                      return _MonogramBadge(initial: initial, size: currentSize);
                    },
                    errorBuilder: (_, __, ___) => _MonogramBadge(initial: initial, size: currentSize),
                  );
                } else {
                  logoContent = _MonogramBadge(initial: initial, size: currentSize);
                }

                return Stack(
                  children: [
                    // Splash backdrop
                    if (backdropOpacity > 0.01)
                      Positioned.fill(
                        child: Opacity(
                          opacity: backdropOpacity,
                          child: Container(
                            color: AppConstants.background,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                if (ringAlpha > 0.01)
                                  Positioned.fill(
                                    child: CustomPaint(
                                      painter: _AmbientRingPainter(
                                        progress: _ringController.value,
                                        alpha: ringAlpha,
                                        center: Offset(size.width / 2, startTop + startSize / 2),
                                        color: AppConstants.primary,
                                      ),
                                    ),
                                  ),
                                Positioned(
                                  top: startTop + startSize + 28 + labelDy,
                                  left: 24,
                                  right: 24,
                                  child: Opacity(
                                    opacity: labelOpacity,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          orgName,
                                          textAlign: TextAlign.center,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.inter(
                                            fontSize: 20,
                                            fontWeight: FontWeight.w800,
                                            letterSpacing: -0.3,
                                            color: AppConstants.onSurface,
                                            decoration: TextDecoration.none,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Text(
                                          Localizations.of<AppLocalizations>(context, AppLocalizations)?.launchPoweredBy ?? 'Powered by Avyam Edu',
                                          style: GoogleFonts.inter(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                            color: AppConstants.onSurfaceVariant,
                                            decoration: TextDecoration.none,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),

                    // Flying Hero Logo
                    if (logoOverlayOpacity > 0.01)
                      Positioned(
                        left: currentLeft,
                        top: currentTop,
                        width: currentSize,
                        height: currentSize,
                        child: Opacity(
                          opacity: logoOverlayOpacity,
                          child: Transform.scale(
                            scale: currentScale,
                            child: Container(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppConstants.primaryContainer,
                                border: Border.all(
                                  color: AppConstants.primary.withValues(alpha: 0.22 * (1.0 - flightT)),
                                  width: 2.0,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppConstants.primary.withValues(alpha: 0.22 * (1.0 - flightT * 0.7)),
                                    blurRadius: 28 * (1.0 - flightT * 0.65),
                                    offset: Offset(0, 10 * (1.0 - flightT * 0.7)),
                                  ),
                                ],
                              ),
                              clipBehavior: Clip.antiAlias,
                              child: logoContent,
                            ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}

class _MonogramBadge extends StatelessWidget {
  final String initial;
  final double size;

  const _MonogramBadge({required this.initial, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppConstants.primary.withValues(alpha: 0.12),
      alignment: Alignment.center,
      child: Text(
        initial,
        style: GoogleFonts.inter(
          color: AppConstants.primary,
          fontWeight: FontWeight.w800,
          fontSize: size * 0.38,
          decoration: TextDecoration.none,
        ),
      ),
    );
  }
}

class _AmbientRingPainter extends CustomPainter {
  final double progress;
  final double alpha;
  final Offset center;
  final Color color;

  _AmbientRingPainter({
    required this.progress,
    required this.alpha,
    required this.center,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    const int count = 22;
    for (int i = 0; i < count; i++) {
      final baseAngle = (i / count) * math.pi * 2;
      final speed = 1.0 + (i % 2) * 0.5;
      final angle = baseAngle + progress * math.pi * 2 * speed;
      final radius = 88.0 + (i % 3) * 12.0;
      final dotSize = 2.0 + (i % 3) * 1.0;
      final pos = Offset(
        center.dx + math.cos(angle) * radius,
        center.dy + math.sin(angle) * radius,
      );
      final paint = Paint()
        ..color = color.withValues(alpha: alpha * 0.35)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(pos, dotSize, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _AmbientRingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.alpha != alpha;
  }
}
