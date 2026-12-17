import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
import '../../../../core/theme/app_semantic_colors.dart';
import '../../../../core/theme/app_text_styles.dart';
import '../../application/account_providers.dart';
import '../../application/username_messages.dart';
import '../../application/username_rules.dart';
import 'auth_widgets.dart';

enum UsernameCheckState { idle, invalid, checking, available, taken, error }

/// Username text field with a 400 ms debounced availability check and
/// alternative suggestions when the name is taken. Stale replies are ignored.
class UsernameField extends ConsumerStatefulWidget {
  const UsernameField({
    required this.controller,
    required this.onStateChanged,
    this.enabled = true,
    this.autofocus = false,
    this.checkInitial = true,
    this.textInputAction = TextInputAction.next,
    this.onSubmitted,
    this.focusNode,
    this.shakeCount = 0,
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<UsernameCheckState> onStateChanged;
  final bool enabled;
  final bool autofocus;
  final bool checkInitial;
  final TextInputAction textInputAction;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;
  final int shakeCount;

  @override
  ConsumerState<UsernameField> createState() => _UsernameFieldState();
}

class _UsernameFieldState extends ConsumerState<UsernameField> {
  static const Duration _debounceDelay = Duration(milliseconds: 400);

  Timer? _debounce;
  int _requestId = 0;
  UsernameCheckState _state = UsernameCheckState.idle;
  UsernameIssue? _issue;
  List<String> _suggestions = <String>[];

  @override
  void initState() {
    super.initState();
    if (widget.checkInitial && widget.controller.text.trim().isNotEmpty) {
      _schedule(widget.controller.text);
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _requestId++;
    if (_state != UsernameCheckState.idle ||
        _issue != null ||
        _suggestions.isNotEmpty) {
      setState(() {
        _state = UsernameCheckState.idle;
        _issue = null;
        _suggestions = <String>[];
      });
    }
    widget.onStateChanged(UsernameCheckState.idle);
    _schedule(value);
  }

  void _schedule(String value) {
    _debounce?.cancel();
    _debounce = Timer(_debounceDelay, () => _check(value));
  }

  void _apply(UsernameCheckState state, {UsernameIssue? issue}) {
    if (!mounted) return;
    setState(() {
      _state = state;
      _issue = issue;
    });
    widget.onStateChanged(state);
  }

  Future<void> _check(String value) async {
    final String name = sanitizeUsername(value);
    if (!mounted) return;
    if (name.isEmpty) {
      setState(() {
        _suggestions = <String>[];
        _state = UsernameCheckState.idle;
        _issue = null;
      });
      widget.onStateChanged(UsernameCheckState.idle);
      return;
    }
    final UsernameIssue? issue = usernameIssue(name);
    if (issue != null) {
      setState(() => _suggestions = <String>[]);
      _apply(UsernameCheckState.invalid, issue: issue);
      return;
    }
    final int requestId = ++_requestId;
    _apply(UsernameCheckState.checking);
    try {
      final bool available = await ref
          .read(authRepositoryProvider)
          .isUsernameAvailable(name);
      if (!mounted || requestId != _requestId) return;
      if (available) {
        setState(() => _suggestions = <String>[]);
        _apply(UsernameCheckState.available);
        return;
      }
      _apply(UsernameCheckState.taken);
      await _loadSuggestions(name, requestId);
    } on Object {
      if (!mounted || requestId != _requestId) return;
      _apply(UsernameCheckState.error);
    }
  }

  Future<void> _loadSuggestions(String base, int requestId) async {
    final List<String> candidates = usernameCandidates(base);
    final List<String> available = <String>[];
    for (final String candidate in candidates) {
      if (!mounted || requestId != _requestId) return;
      try {
        final bool ok = await ref
            .read(authRepositoryProvider)
            .isUsernameAvailable(candidate);
        if (ok) available.add(candidate);
      } on Object {
        break;
      }
      if (available.length >= 3) break;
    }
    if (!mounted || requestId != _requestId) return;
    setState(() => _suggestions = available);
  }

  String? _statusText(AppLocalizations l10n) {
    return switch (_state) {
      UsernameCheckState.idle => null,
      UsernameCheckState.checking => l10n.usernameChecking,
      UsernameCheckState.available => l10n.usernameAvailable,
      UsernameCheckState.taken => l10n.usernameTaken,
      UsernameCheckState.error => l10n.usernameCheckFailed,
      UsernameCheckState.invalid =>
        _issue == null ? l10n.usernameInvalidChars : usernameIssueMessage(l10n, _issue!),
    };
  }

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    final AppSemanticColors semantic = AppSemanticColors.of(context);
    final AppLocalizations l10n = context.l10n;
    final String? status = _statusText(l10n);

    final bool available = _state == UsernameCheckState.available;
    final bool bad = _state == UsernameCheckState.taken ||
        _state == UsernameCheckState.error ||
        _state == UsernameCheckState.invalid;
    final Color? accent = available
        ? semantic.success
        : bad
            ? scheme.error
            : (_state == UsernameCheckState.checking ? scheme.primary : null);
    final Color statusColor = available
        ? semantic.success
        : bad
            ? scheme.error
            : scheme.onSurfaceVariant;

    final Widget? suffix = switch (_state) {
      UsernameCheckState.checking => SizedBox(
          width: 16,
          height: 16,
          child: CircularProgressIndicator(
            strokeWidth: 1.8,
            color: scheme.onSurfaceVariant,
          ),
        ),
      UsernameCheckState.available => Icon(
          PhosphorIconsRegular.checkCircle,
          size: 20,
          color: semantic.success,
        ),
      UsernameCheckState.taken ||
      UsernameCheckState.error ||
      UsernameCheckState.invalid => Icon(
          PhosphorIconsRegular.xCircle,
          size: 20,
          color: scheme.error,
        ),
      UsernameCheckState.idle => null,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        AuthTextField(
          controller: widget.controller,
          label: l10n.authUsername,
          prefixIcon: PhosphorIconsRegular.user,
          prefixText: '@',
          suffix: suffix,
          enabled: widget.enabled,
          autofocus: widget.autofocus,
          focusNode: widget.focusNode,
          ltr: true,
          maxLength: 20,
          textInputAction: widget.textInputAction,
          keyboardType: TextInputType.text,
          autofillHints: const <String>[AutofillHints.username],
          onChanged: _onChanged,
          onSubmitted: widget.onSubmitted,
          shakeCount: widget.shakeCount,
          errorText: _state == UsernameCheckState.invalid && _issue != null
              ? usernameIssueMessage(l10n, _issue!)
              : null,
          statusText: status,
          statusColor: statusColor,
          statusIcon: switch (_state) {
            UsernameCheckState.available => PhosphorIconsRegular.checkCircle,
            UsernameCheckState.taken ||
            UsernameCheckState.error ||
            UsernameCheckState.invalid => PhosphorIconsRegular.xCircle,
            _ => null,
          },
          accentColor: accent,
        ),
        AnimatedSize(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          alignment: Alignment.topCenter,
          child: _suggestions.isEmpty
              ? const SizedBox(width: double.infinity)
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const SizedBox(height: AppSizes.sm),
                    Text(
                      l10n.usernameSuggestionsTitle,
                      style: AppTextStyles.label.copyWith(
                        fontSize: 12,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: AppSizes.xs),
                    Wrap(
                      spacing: AppSizes.sm,
                      runSpacing: AppSizes.sm,
                      children: <Widget>[
                        for (final String suggestion in _suggestions)
                          ActionChip(
                            label: Text('@$suggestion'),
                            labelStyle: AppTextStyles.label.copyWith(
                              fontSize: 12,
                              color: scheme.onSurface,
                            ),
                            backgroundColor: scheme.surfaceContainerHigh,
                            side: BorderSide(color: scheme.outlineVariant),
                            onPressed: widget.enabled
                                ? () {
                                    widget.controller.text = suggestion;
                                    _onChanged(suggestion);
                                  }
                                : null,
                          ),
                      ],
                    ),
                  ],
                ),
        ),
      ],
    );
  }
}
