import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// Lets the user send a destination coordinate to Google Maps or Waze.
Future<void> showNavigationChoices({
  required BuildContext context,
  required double latitude,
  required double longitude,
  double? originLatitude,
  double? originLongitude,
}) async {
  final choice = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Open directions with',
                style: Theme.of(sheetContext).textTheme.titleLarge),
            const SizedBox(height: 12),
            ListTile(
              leading: const Icon(Icons.map_outlined),
              title: const Text('Google Maps'),
              onTap: () => Navigator.pop(sheetContext, 'google'),
            ),
            ListTile(
              leading: const Icon(Icons.navigation_outlined),
              title: const Text('Waze'),
              onTap: () => Navigator.pop(sheetContext, 'waze'),
            ),
          ],
        ),
      ),
    ),
  );
  if (choice == null || !context.mounted) return;

  final destination = '$latitude,$longitude';
  final Uri uri;
  if (choice == 'waze') {
    uri = Uri.https('waze.com', '/ul', {
      'll': destination,
      'navigate': 'yes',
    });
  } else {
    final origin = originLatitude != null && originLongitude != null
        ? '$originLatitude,$originLongitude'
        : null;
    uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': destination,
      'travelmode': 'driving',
      if (origin != null) 'origin': origin,
      'dir_action': 'navigate',
    });
  }

  final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
  if (!opened && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Could not open the selected maps app.')),
    );
  }
}
