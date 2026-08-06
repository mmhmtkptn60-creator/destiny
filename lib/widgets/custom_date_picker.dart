import 'package:flutter/material.dart';

class CustomDatePicker extends StatefulWidget {
  final Function(int day, int month, int year) onDateSelected;

  const CustomDatePicker({
    super.key,
    required this.onDateSelected,
  });

  @override
  State<CustomDatePicker> createState() => _CustomDatePickerState();
}

class _CustomDatePickerState extends State<CustomDatePicker> {
  int selectedDay = 22;
  String selectedMonth = 'Aug';
  int selectedYear = 2020;

  final List<int> days = List.generate(31, (index) => index + 1);
  final List<String> months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];
  final List<int> years = List.generate(124, (index) => 2024 - index);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: MediaQuery.of(context).size.width * 0.9,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(child: _buildSelector(days.map((e) => e.toString()).toList(), selectedDay.toString(), (value) {
                setState(() {
                  selectedDay = int.parse(value);
                });
              })),
              const SizedBox(width: 10),
              Expanded(child: _buildSelector(months, selectedMonth, (value) {
                setState(() {
                  selectedMonth = value;
                });
              })),
              const SizedBox(width: 10),
              Expanded(child: _buildSelector(years.map((e) => e.toString()).toList(), selectedYear.toString(), (value) {
                setState(() {
                  selectedYear = int.parse(value);
                });
              })),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: const Text(
                  'CANCEL',
                  style: TextStyle(
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  widget.onDateSelected(
                    selectedDay,
                    months.indexOf(selectedMonth) + 1,
                    selectedYear,
                  );
                  Navigator.of(context).pop();
                },
                child: const Text(
                  'OK',
                  style: TextStyle(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSelector(List<String> items, String selected, Function(String) onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.grey[200],
        borderRadius: BorderRadius.circular(12),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(
          canvasColor: Colors.white,
        ),
        child: DropdownButton<String>(
          value: selected,
          isExpanded: true,
          icon: const Icon(Icons.arrow_drop_down, color: Colors.black),
          underline: const SizedBox(),
          items: items.map((String value) {
            return DropdownMenuItem<String>(
              value: value,
              child: Text(
                value,
                style: const TextStyle(
                  color: Colors.black,
                  fontSize: 14,
                ),
              ),
            );
          }).toList(),
          onChanged: (value) {
            if (value != null) {
              onChanged(value);
            }
          },
        ),
      ),
    );
  }
}
