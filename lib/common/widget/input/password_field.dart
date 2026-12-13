import 'package:material_ui/material_ui.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:fzu_assistant/l10n/app_localizations.dart';

class PasswordField extends HookWidget {
  const PasswordField({
    super.key,
    required this.controller,
    this.enabled = true,
    this.onSubmitted,
    this.focusNode,
  });
  final TextEditingController controller;
  final bool enabled;
  final ValueChanged<String>? onSubmitted;
  final FocusNode? focusNode;

  @override
  Widget build(BuildContext context) {
    final obscure = useState(true);
    final l10n = AppLocalizations.of(context)!;
    return TextField(
      controller: controller,
      focusNode: focusNode,
      enabled: enabled,
      obscureText: obscure.value,
      autofillHints: const [AutofillHints.password],
      onSubmitted: onSubmitted,
      decoration: InputDecoration(
        labelText: l10n.password,
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: obscure.value ? l10n.showPassword : l10n.hidePassword,
          icon: Icon(obscure.value ? Icons.visibility_off : Icons.visibility),
          onPressed: enabled ? () => obscure.value = !obscure.value : null,
        ),
      ),
    );
  }
}
