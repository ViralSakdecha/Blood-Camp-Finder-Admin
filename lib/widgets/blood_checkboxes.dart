import 'package:flutter/material.dart';
class BloodRequiredCheckboxes extends StatefulWidget {
  final List<String> initialSelection;
  final Function(List<String>) onSelectionChanged;

  const BloodRequiredCheckboxes({
    super.key,
    required this.initialSelection,
    required this.onSelectionChanged,
  });

  @override
  State<BloodRequiredCheckboxes> createState() => _BloodRequiredCheckboxesState();
}

class _BloodRequiredCheckboxesState extends State<BloodRequiredCheckboxes> {
  late Set<String> _selectedBloodGroups;
  final List<String> _allBloodGroups = ['A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'];

  @override
  void initState() {
    super.initState();
    _selectedBloodGroups = Set<String>.from(widget.initialSelection);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Blood Required',
          style: Theme.of(context).textTheme.titleSmall?.copyWith(color: Colors.grey.shade600),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8.0,
          runSpacing: 4.0,
          children: _allBloodGroups.map((group) {
            final isSelected = _selectedBloodGroups.contains(group);
            return FilterChip(
              label: Text(group),
              selected: isSelected,
              onSelected: (bool selected) {
                setState(() {
                  if (selected) {
                    _selectedBloodGroups.add(group);
                  } else {
                    _selectedBloodGroups.remove(group);
                  }
                });
                widget.onSelectionChanged(_selectedBloodGroups.toList());
              },
              selectedColor: Theme.of(context).primaryColor.withOpacity(0.2),
              checkmarkColor: Theme.of(context).primaryColor,
            );
          }).toList(),
        ),
      ],
    );
  }
}
