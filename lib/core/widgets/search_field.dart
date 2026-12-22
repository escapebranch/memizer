import 'package:material_ui/material_ui.dart';

import 'duo_icon.dart';

/// A text field for live search, with a clear button once there is text.
/// Tapping anywhere else puts the keyboard away.
class SearchField extends StatefulWidget {
  const SearchField({
    super.key,
    required this.hint,
    required this.onChanged,
    this.autofocus = false,
  });

  final String hint;
  final ValueChanged<String> onChanged;

  /// Opens the keyboard as soon as the field appears.
  final bool autofocus;

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _clear() {
    _controller.clear();
    widget.onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      autofocus: widget.autofocus,
      // Mobile text fields keep focus by default, which leaves the cursor
      // blinking and the keyboard up after the user has moved on.
      onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      textInputAction: .search,
      decoration: InputDecoration(
        hintText: widget.hint,
        prefixIcon: const DuoIcon(DuoIcons.search, size: 20),
        suffixIcon: ListenableBuilder(
          listenable: _controller,
          builder: (context, _) => _controller.text.isEmpty
              ? const SizedBox.shrink()
              : IconButton(
                  onPressed: _clear,
                  tooltip: 'Clear',
                  icon: const DuoIcon(DuoIcons.close, size: 18),
                ),
        ),
      ),
    );
  }
}
