import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';
import '../constants.dart';

/// WhatsApp-style link preview: thumbnail on top, bold title, muted
/// description, and the domain shown small below. The whole card is
/// tappable and opens the link externally. Used both as the "before you
/// submit" preview in the study-material create form and wherever study
/// materials carrying a shared link are listed (teacher and student views).
class LinkPreviewCard extends StatelessWidget {
  final String url;
  final String? title;
  final String? description;
  final String? image;

  const LinkPreviewCard({
    Key? key,
    required this.url,
    this.title,
    this.description,
    this.image,
  }) : super(key: key);

  String get _domain {
    try {
      final host = Uri.parse(url).host;
      return host.startsWith('www.') ? host.substring(4) : host;
    } catch (_) {
      return url;
    }
  }

  Future<void> _open() async {
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasImage = image != null && image!.trim().isNotEmpty;

    return GestureDetector(
      onTap: _open,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: AppConstants.surfaceContainerLow,
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          border: Border.all(color: AppConstants.outlineVariant),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (hasImage)
              Image.network(
                image!,
                height: 140,
                width: double.infinity,
                fit: BoxFit.cover,
                loadingBuilder: (ctx, child, progress) {
                  if (progress == null) return child;
                  return Container(
                    height: 140,
                    color: AppConstants.outlineVariant.withOpacity(0.3),
                    child: const Center(
                      child: SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(color: AppConstants.primary, strokeWidth: 2),
                      ),
                    ),
                  );
                },
                errorBuilder: (ctx, _, __) => _fallbackTile(),
              )
            else
              _fallbackTile(),
            Padding(
              padding: const EdgeInsets.all(AppConstants.spaceSm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    (title != null && title!.trim().isNotEmpty) ? title!.trim() : url,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.inter(
                      textStyle: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.bold, color: AppConstants.onSurface),
                    ),
                  ),
                  if (description != null && description!.trim().isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      description!.trim(),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        textStyle: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w500, color: AppConstants.onSurfaceVariant),
                      ),
                    ),
                  ],
                  const SizedBox(height: 5),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.link_rounded, size: 12, color: AppConstants.outline),
                      const SizedBox(width: 4),
                      Flexible(
                        child: Text(
                          _domain,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            textStyle: const TextStyle(fontSize: 9, fontWeight: FontWeight.w700, color: AppConstants.outline, letterSpacing: 0.3),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _fallbackTile() {
    return Container(
      height: 84,
      width: double.infinity,
      color: AppConstants.outlineVariant.withOpacity(0.35),
      child: const Center(child: Icon(Icons.public_rounded, size: 30, color: AppConstants.outline)),
    );
  }
}
