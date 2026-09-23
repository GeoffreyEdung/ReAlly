import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class AdCarouselBanner extends StatefulWidget {
  final String zipCode;

  const AdCarouselBanner({super.key, required this.zipCode});

  @override
  State<AdCarouselBanner> createState() => _AdCarouselBannerState();
}

class _AdCarouselBannerState extends State<AdCarouselBanner> {
  final PageController _pageController = PageController();
  Timer? _timer;
  int _currentPage = 0;
  int _lastDocCount = -1;

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  void _startTimer(int pageCount) {
    _timer?.cancel();
    if (pageCount <= 1) return; // No need to cycle if only 1 ad

    _timer = Timer.periodic(const Duration(seconds: 15), (Timer timer) {
      if (_pageController.hasClients) {
        _currentPage = (_currentPage + 1) % pageCount;
        _pageController.animateToPage(
          _currentPage,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOut,
        );
      }
    });
  }

  Future<void> _handleAdClick(String docId, String? url) async {
    if (url == null || url.isEmpty) return;
    
    // Increment clicks
    FirebaseFirestore.instance.collection('ads').doc(docId).update({
      'clicks': FieldValue.increment(1),
    }).catchError((_) {});

    // Launch URL
    final uri = Uri.tryParse(url);
    if (uri != null && await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.zipCode.isEmpty) return const SizedBox.shrink();

    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('ads')
          .where('active', isEqualTo: true)
          .where('zipCode', isEqualTo: widget.zipCode)
          .limit(4) // Max 4 ads per zip code
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const SizedBox.shrink(); // Hide if no ads
        }

        final docs = snapshot.data!.docs;
        
        // Reset and restart timer ONLY if docs length changed
        if (_lastDocCount != docs.length) {
          _lastDocCount = docs.length;
          // Use Future.microtask to avoid state modification during build phase
          Future.microtask(() => _startTimer(docs.length));
        }

        return Container(
          height: 100, // Fixed banner height
          width: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              )
            ],
          ),
          clipBehavior: Clip.antiAlias,
          child: PageView.builder(
            controller: _pageController,
            physics: const NeverScrollableScrollPhysics(), // Auto-cycle only
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final data = docs[index].data() as Map<String, dynamic>;
              final imageUrl = data['imageUrl'] ?? '';
              final url = data['destinationUrl'];

              return GestureDetector(
                onTap: () => _handleAdClick(docs[index].id, url),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    image: imageUrl.isNotEmpty
                        ? DecorationImage(
                            image: NetworkImage(imageUrl),
                            fit: BoxFit.cover,
                          )
                        : null,
                  ),
                  child: imageUrl.isEmpty
                      ? const Center(child: Text("Ad Setup Error", style: TextStyle(color: Colors.grey)))
                      : null,
                ),
              );
            },
          ),
        );
      },
    );
  }
}
