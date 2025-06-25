import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class MyPieChart extends StatelessWidget {
  const MyPieChart({super.key});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center, // Center aligns the row
      children: [
        // Pie Chart
        SizedBox(
          height: 200,
          width: 200, // Set width to avoid overflow
          child: PieChart(
            PieChartData(
              sections: [
                PieChartSectionData(
                  value: 10,
                  color: const Color(0xffFFBB3C),
                  title: '10%', // Optional: Show percentage inside the chart
                  radius: 50,
                ),
                PieChartSectionData(
                  value: 40,
                  color: const Color(0xff0BEBC9),
                  title: '40%',
                  radius: 50,
                ),
                PieChartSectionData(
                  value: 50,
                  color: const Color(0xffF7692C),
                  title: '50%',
                  radius: 50,
                ),
              ],
            ),
          ),
        ),

        const SizedBox(width: 20), // Space between chart and legend

        // Legend
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: const [
            LegendItem(color: Color(0xffFFBB3C), text: "Superfan"),
            LegendItem(color: Color(0xff0BEBC9), text: "Free tier"),
            LegendItem(color: Color(0xffF7692C), text: "Superlistners"),
          ],
        ),
      ],
    );
  }
}

// Custom Widget for Legend Item
class LegendItem extends StatelessWidget {
  final Color color;
  final String text;

  const LegendItem({super.key, required this.color, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(text, style: const TextStyle(fontSize: 16)),
        ],
      ),
    );
  }
}
