import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';

import 'theme.dart';

bool _checking = false;
bool _dialogOpen = false;

/// Checks Google Play for a newer version and forces an immediate
/// full-screen update flow before the user can continue using the app.
Future<void> checkForMandatoryUpdate(BuildContext context) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  if (_checking) return;
  _checking = true;

  try {
    final info = await InAppUpdate.checkForUpdate();
    final needsUpdate =
        info.updateAvailability == UpdateAvailability.updateAvailable ||
        info.updateAvailability ==
            UpdateAvailability.developerTriggeredUpdateInProgress;

    if (!needsUpdate || !info.immediateUpdateAllowed) return;

    final result = await InAppUpdate.performImmediateUpdate();
    if (result != AppUpdateResult.success && context.mounted) {
      _showRequiredUpdateDialog(context);
    }
  } catch (_) {
    // Expected on debug builds, emulators, or sideloaded APKs not from Play Store.
  } finally {
    _checking = false;
  }
}

void _showRequiredUpdateDialog(BuildContext context) {
  if (_dialogOpen) return;
  _dialogOpen = true;
  showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: AlertDialog(
        backgroundColor: cream,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Update Required', style: serif(22, color: wine)),
        content: const Text(
          'A newer version of JMV is available on Google Play. Please update the app to continue.',
          style: TextStyle(fontSize: 14, color: Color(0xFF3A1A1A)),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: wine),
            onPressed: () {
              Navigator.of(ctx).pop();
              _dialogOpen = false;
              checkForMandatoryUpdate(context);
            },
            child: const Text('Update Now'),
          ),
        ],
      ),
    ),
  ).whenComplete(() => _dialogOpen = false);
}
