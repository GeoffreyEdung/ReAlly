import 'package:flutter/material.dart';
import 'package:really/utils/images.dart';

class BookingsCard extends StatelessWidget {
  final String? imagePath;
  final String? address;
  final String? type;
  final String? status;
  final String? date;

  const BookingsCard({
    super.key,
    this.imagePath,
    this.address,
    this.type,
    this.status,
    this.date,
  });

  Color _getStatusColor() {
    switch (status?.toLowerCase()) {
      case 'scheduled':
      case 'awaiting approval':
        return Colors.blue;
      case 'in progress':
        return Colors.orange;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  IconData _getStatusIcon() {
    switch (status?.toLowerCase()) {
      case 'scheduled':
      case 'awaiting approval':
        return Icons.schedule;
      case 'in progress':
        return Icons.pending;
      case 'completed':
        return Icons.check_circle;
      case 'cancelled':
        return Icons.cancel;
      default:
        return Icons.info;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color:
              Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.05),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          _buildThumbnail(context),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  address ?? "",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(Icons.work_outline,
                        size: 14,
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        type ?? "Service",
                        style: TextStyle(
                            fontSize: 12,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Icon(Icons.access_time,
                        size: 14,
                        color: Theme.of(context).colorScheme.onSurfaceVariant),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        date ?? "",
                        style: TextStyle(
                            fontSize: 12,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                // Status Badge
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getStatusColor().withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: _getStatusColor().withValues(alpha: 0.3),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        _getStatusIcon(),
                        size: 14,
                        color: _getStatusColor(),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        status ?? "Unknown",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: _getStatusColor(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 15),
        ],
      ),
    );
  }
  Widget _buildThumbnail(BuildContext context) {
    IconData iconData = Icons.work;
    Color iconColor = Colors.grey;
    Color bgColor = Colors.grey.withValues(alpha: 0.1);

    final String t = type?.toLowerCase() ?? '';

    if (t.contains('sign')) {
      iconData = Icons.signpost;
      iconColor = Colors.orange;
      bgColor = Colors.orange.withValues(alpha: 0.1);
    } else if (t.contains('photo') || t.contains('camera')) {
      iconData = Icons.house;
      iconColor = Colors.blue;
      bgColor = Colors.blue.withValues(alpha: 0.1);
    } else if (t.contains('inquiry') || t.contains('general')) {
      iconData = Icons.help_outline;
      iconColor = const Color(0xFF475569); // Slate-600
      bgColor = const Color(0xFF475569).withValues(alpha: 0.1);
    } else if (t.contains('ally') || t.contains('runner')) {
      iconData = Icons.directions_run;
      iconColor = Colors.green;
      bgColor = Colors.green.withValues(alpha: 0.1);
    } else {
      // Fallback
      return ClipRRect(
        borderRadius: BorderRadius.circular(8),
        child: Image.asset(
          Images.lockBox,
          width: 80,
          height: 80,
          fit: BoxFit.cover,
        ),
      );
    }

    return Container(
      width: 80,
      height: 80,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Center(
        child: Icon(
          iconData,
          size: 40,
          color: iconColor,
        ),
      ),
    );
  }
}

