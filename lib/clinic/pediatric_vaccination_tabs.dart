import 'package:flutter/material.dart';

class PediatricVaccinationTabs extends StatefulWidget {
  const PediatricVaccinationTabs({
    super.key,
    required this.basic,
    required this.additional,
    required this.isArabic,
  });

  final Widget basic;
  final Widget additional;
  final bool isArabic;

  @override
  State<PediatricVaccinationTabs> createState() =>
      _PediatricVaccinationTabsState();
}

class _PediatricVaccinationTabsState extends State<PediatricVaccinationTabs> {
  int _selected = 0;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F6FA),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFDDE8F1)),
          ),
          child: Row(
            children: [
              Expanded(child: _tab(0, widget.isArabic ? 'الأساسية' : 'Core')),
              const SizedBox(width: 4),
              Expanded(
                child: _tab(1, widget.isArabic ? 'الإضافية' : 'Additional'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: KeyedSubtree(
            key: ValueKey(_selected),
            child: _selected == 0 ? widget.basic : widget.additional,
          ),
        ),
      ],
    );
  }

  Widget _tab(int index, String label) {
    final selected = _selected == index;
    return InkWell(
      borderRadius: BorderRadius.circular(11),
      onTap: () => setState(() => _selected = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        alignment: Alignment.center,
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: selected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          boxShadow: selected
              ? const [
                  BoxShadow(
                    color: Color(0x130F2942),
                    blurRadius: 8,
                    offset: Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? const Color(0xFF0F5FA8) : const Color(0xFF6B7D8F),
            fontSize: 12,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}
