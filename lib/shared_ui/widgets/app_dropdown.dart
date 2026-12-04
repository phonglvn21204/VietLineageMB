import 'package:flutter/material.dart';

class AppDropdown<T> extends StatelessWidget {
  const AppDropdown(
      {super.key,
      required this.value,
      required this.decoration,
      required this.items,
      required this.onChanged,
      this.isExpanded = true});
  final T? value;
  final InputDecoration decoration;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?>? onChanged;
  final bool isExpanded;

  @override
  Widget build(BuildContext context) => InputDecorator(
        decoration: decoration.copyWith(enabled: onChanged != null),
        child: DropdownButtonHideUnderline(
            child: DropdownButton<T>(
                value: value,
                isExpanded: isExpanded,
                itemHeight: null,
                items: items,
                onChanged: onChanged)),
      );
}
