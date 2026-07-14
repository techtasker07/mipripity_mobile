import 'package:flutter/material.dart';

import '../config/theme.dart';

enum AppFeedbackType { success, error, info }

class AppFeedback {
  static void show(
    BuildContext context,
    String message, {
    AppFeedbackType type = AppFeedbackType.info,
    String? title,
  }) {
    final color = switch (type) {
      AppFeedbackType.success => const Color(0xFF16A34A),
      AppFeedbackType.error => AppTheme.errorColor,
      AppFeedbackType.info => AppTheme.primaryColor,
    };
    final icon = switch (type) {
      AppFeedbackType.success => Icons.check_circle_rounded,
      AppFeedbackType.error => Icons.error_rounded,
      AppFeedbackType.info => Icons.info_rounded,
    };
    final heading = title ??
        switch (type) {
          AppFeedbackType.success => 'Successful',
          AppFeedbackType.error => 'Action needed',
          AppFeedbackType.info => 'Notice',
        };

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        elevation: 0,
        backgroundColor: Colors.transparent,
        margin: const EdgeInsets.fromLTRB(14, 0, 14, 18),
        duration: const Duration(seconds: 4),
        content: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.25)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: color, size: 21),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      heading,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _friendly(message),
                      style: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 11,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static String _friendly(String message) {
    final lower = message.toLowerCase();
    if (lower.contains('invalid login') ||
        lower.contains('invalid credentials')) {
      return 'The email or password entered is not correct. Please review it and try again.';
    }
    if (lower.contains('network') || lower.contains('socket')) {
      return 'Connection could not be completed. Please check your internet and try again.';
    }
    if (lower.contains('duplicate key') || lower.contains('already exists')) {
      return 'This record already exists. Please review the details before trying again.';
    }
    if (lower.contains('not authenticated') || lower.contains('sign in')) {
      return 'Please sign in to continue with this action.';
    }
    if (lower.startsWith('exception:')) {
      return message.substring('exception:'.length).trim();
    }
    return message;
  }
}
