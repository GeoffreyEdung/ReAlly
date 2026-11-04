import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:really/utils/ad_dismissal_manager.dart';
import 'package:really/utils/really_colors.dart';
import 'package:url_launcher/url_launcher.dart';

/// Consumer App Ad Display Component
///
/// Implements PRD Section 2:
/// - Distinct sponsored banner along the bottom of the screen.
/// - Filters by both [zipCode] and [consumerView] ('broker' | 'freelancer' | 'signWrangler').
/// - Rotates on a 15-second cycle among up to 4 active, paid, approved placements.
/// - Includes logo/photo, business name, description, clickable destination URL, and 'X' dismissal.
/// - Tapping 'X' temporarily dismisses the ad for the user's session without affecting billing.
/// - If no eligible ads exist or all have been dismissed, displays nothing (no empty banner).
class AdCarouselBanner extends StatefulWidget {
  /// Master toggle for Ad Sales.
  /// Set to false during platform bootstrapping (Phase 1: Bootstrapping Allies, Brokers, Sign Wranglers).
  /// Activates when platform hits 100+ active users.
  static const bool isEnabled = false;

  final String zipCode;
  final String consumerView; // 'broker', 'freelancer', or 'signWrangler'

  const AdCarouselBanner({
    super.key,
    required this.zipCode,
    this.consumerView = 'broker',
  });

  @override
  State<AdCarouselBanner> createState() => _AdCarouselBannerState();
}

class _AdCarouselBannerState extends State<AdCarouselBanner> {
  final PageController _pageController = PageController();
  Timer? _timer;
  int _currentPage = 0;
  int _lastDocCount = -1;

  @override
  void initState() {
    super.initState();
    if (AdCarouselBanner.isEnabled) {
      AdDismissalManager.instance.addListener(_onDismissalChanged);
    }
  }

  @override
  void dispose() {
    if (AdCarouselBanner.isEnabled) {
      AdDismissalManager.instance.removeListener(_onDismissalChanged);
    }
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _onDismissalChanged() {
    if (mounted) setState(() {});
  }

  void _startTimer(int pageCount) {
    _timer?.cancel();
    if (pageCount <= 1) return; // No cycling needed if only 1 ad

    _timer = Timer.periodic(const Duration(seconds: 15), (Timer timer) {
      if (_pageController.hasClients && mounted) {
        _currentPage = (_currentPage + 1) % pageCount;
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  Future<void> _handleAdClick(String docId, String? url) async {
    if (url == null || url.trim().isEmpty) return;

    // Track analytics click
    FirebaseFirestore.instance.collection('ads').doc(docId).update({
      'clicks': FieldValue.increment(1),
    }).catchError((_) {});

    final uri = Uri.tryParse(url.trim());
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _handleDismiss(String docId, int totalVisible) {
    AdDismissalManager.instance.dismiss(docId);
    if (totalVisible > 1 && _pageController.hasClients) {
      final nextPage = _currentPage % (totalVisible - 1);
      _currentPage = nextPage;
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!AdCarouselBanner.isEnabled || widget.zipCode.trim().isEmpty) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('ads')
          .where('active', isEqualTo: true)
          .where('zipCode', isEqualTo: widget.zipCode.trim())
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink();
        }

        // Filter by consumer view & session dismissal
        final eligibleDocs = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final docView = (data['consumerView'] ?? 'broker').toString().toLowerCase();
          final targetView = widget.consumerView.toLowerCase();
          
          // Match view (or if ad is set to all views)
          final matchesView = docView == targetView || docView == 'all' || docView.isEmpty;
          final isNotDismissed = !AdDismissalManager.instance.isDismissed(doc.id);
          return matchesView && isNotDismissed;
        }).take(4).toList(); // Max 4 placements per view per ZIP

        if (eligibleDocs.isEmpty) {
          return const SizedBox.shrink();
        }

        // Restart 15s timer when visible count changes
        if (_lastDocCount != eligibleDocs.length) {
          _lastDocCount = eligibleDocs.length;
          Future.microtask(() => _startTimer(eligibleDocs.length));
        }

        final isDark = Theme.of(context).brightness == Brightness.dark;

        return Container(
          height: 82,
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E212B) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.1)
                  : Colors.black.withValues(alpha: 0.08),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: PageView.builder(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: eligibleDocs.length,
            itemBuilder: (context, index) {
              final doc = eligibleDocs[index];
              final data = doc.data() as Map<String, dynamic>;
              final String businessName = data['businessName'] ?? data['title'] ?? 'Sponsored Partner';
              final String description = data['description'] ?? 'Local real estate services in your area';
              final String? imageUrl = data['imageUrl'];
              final String? destinationUrl = data['destinationUrl'];

              return Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: () => _handleAdClick(doc.id, destinationUrl),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        // 1. Logo / Image
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            width: 50,
                            height: 50,
                            color: isDark ? Colors.grey[850] : Colors.grey[100],
                            child: (imageUrl != null && imageUrl.isNotEmpty)
                                ? CachedNetworkImage(
                                    imageUrl: imageUrl,
                                    fit: BoxFit.cover,
                                    placeholder: (_, __) => Center(
                                      child: SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: ReallyColors.primaryOrange.withValues(alpha: 0.5),
                                        ),
                                      ),
                                    ),
                                    errorWidget: (_, __, ___) => const Icon(
                                      Icons.storefront,
                                      color: ReallyColors.primaryOrange,
                                      size: 26,
                                    ),
                                  )
                                : const Icon(
                                    Icons.campaign_outlined,
                                    color: ReallyColors.primaryOrange,
                                    size: 26,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),

                        // 2. Business details & description
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      businessName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: isDark ? Colors.white : Colors.black87,
                                        letterSpacing: -0.2,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                                    decoration: BoxDecoration(
                                      color: ReallyColors.primaryOrange.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: const Text(
                                      "Ad",
                                      style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                        color: ReallyColors.primaryOrange,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 3),
                              Text(
                                description,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark ? Colors.grey[400] : Colors.grey[600],
                                  height: 1.25,
                                ),
                              ),
                            ],
                          ),
                        ),

                        // 3. Temporary Dismiss Button (X)
                        IconButton(
                          icon: Icon(
                            Icons.close,
                            size: 16,
                            color: isDark ? Colors.grey[500] : Colors.grey[400],
                          ),
                          splashRadius: 18,
                          tooltip: 'Dismiss advertisement',
                          onPressed: () => _handleDismiss(doc.id, eligibleDocs.length),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
