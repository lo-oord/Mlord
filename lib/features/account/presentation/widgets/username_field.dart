import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

import '../../../../core/constants/app_sizes.dart';
import '../../../../core/l10n/l10n.dart';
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
    super.key,
  });

  final TextEditingController controller;
  final ValueChanged<UsernameCheckState> onStateChanged;
  final bool enabled;
  final bool autofocus;
  final bool checkInitial;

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
      setState(() => _suggestions = <String>[]);
      _apply(UsernameCheckState.invalid, issue: UsernameIssue.empty);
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
    final AppLocalizations l10n = context.l10n;
    final String? status = _statusText(l10n);
    final Color statusColor = switch (_state) {
      UsernameCheckState.available => scheme.primary,
      UsernameCheckState.taken ||
      UsernameCheckState.error => scheme.error,
      UsernameCheckState.invalid => scheme.error,
      _ => scheme.onSurfaceVariant,
    };
    final IconData? statusIcon = switch (_state) {
      UsernameCheckState.available => PhosphorIconsRegular.checkCircle,
      UsernameCheckState.taken ||
      UsernameCheckState.error ||
      UsernameCheckState.invalid => PhosphorIconsRegular.xCircle,
      UsernameCheckState.checking => PhosphorIconsRegular.circleNotch,
      UsernameCheckState.idle => null,
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        TextField(
          controller: widget.controller,
          enabled: widget.enabled,
          autofocus: widget.autofocus,
          autocorrect: false,
          enableSuggestions: false,
          maxLength: 20,
          textInputAction: TextInputAction.next,
          keyboardType: TextInputType.text,
          onChanged: _onChanged,
          style: AppTextStyles.body,
          decoration: authInputDecoration(
            context,
            label: l10n.authUsername,
            prefixText: '@',
            prefixIcon: const Icon(PhosphorIconsRegular.user, size: 19),
            helperText: l10n.authUsernameHint,
            counterText: '',
            errorText: _state == UsernameCheckState.invalid && _issue != null
                ? usernameIssueMessage(l10n, _issue!)
                : null,
            enabled: widget.enabled,
          ),
        ),
        if (status != null)
          Padding(
            padding: const EdgeInsetsDirectional.only(
              top: AppSizes.xs,
              start: AppSizes.xs,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (statusIcon != null) ...<Widget>[
                  Icon(
                    statusIcon,
                    size: 15,
                    color: statusColor,
                  ),
                  const SizedBox(width: AppSizes.xs),
                ],
                Expanded(
                  child: Text(
                    status,
                    style: AppTextStyles.label.copyWith(
                      fontSize: 12,
                      color: statusColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (_suggestions.isNotEmpty) ...<Widget>[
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
      ],
    );
  }
}
