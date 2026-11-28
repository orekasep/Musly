import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class AirPlayButton extends StatelessWidget {
  final Color tintColor;
  final double size;

  static const _channel = MethodChannel('musly/airplay');

  const AirPlayButton({
    super.key,
    this.tintColor = Colors.white,
    this.size = 24,
  });

  static Future<void> showRoutePicker() async {
    try {
      await _channel.invokeMethod('showPicker');
    } catch (e) {
      debugPrint('[AirPlay] Error showing route picker: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!Platform.isIOS) return const SizedBox.shrink();

    return IconButton(
      icon: Icon(
        Icons.airplay_rounded,
        size: size,
        color: tintColor,
      ),
      padding: EdgeInsets.zero,
      constraints: BoxConstraints(
        minWidth: size + 16,
        minHeight: size + 16,
      ),
      tooltip: 'AirPlay',
      onPressed: () {
        HapticFeedback.lightImpact();
        showRoutePicker();
      },
    );
  }
}
