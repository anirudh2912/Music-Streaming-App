// import 'package:charts_flutter/flutter.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class SuperBarChart extends StatelessWidget {
  const SuperBarChart({super.key});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 200,
      width: 180,
      child: BarChart(
          BarChartData(
            alignment: BarChartAlignment.center,
            titlesData: FlTitlesData(
              topTitles: AxisTitles(),
              rightTitles: AxisTitles(
                sideTitles: SideTitles(showTitles: false)
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(showTitles: false, reservedSize: 40),
              ),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) {
                    switch (value.toInt()) {
                      case 0:
                        return const Text("Cat A");
                      case 1:
                        return const Text("Cat B");
                      default:
                        return Container();
                    }
                  },
                  reservedSize: 30,
                ),
              ),
            ),
            gridData: FlGridData(show: false),
            borderData: FlBorderData(show: false),
            barGroups: [
              BarChartGroupData(
                x: 0,
                barRods: [
                  BarChartRodData(toY: 40, color: Color(0xffc3e1f9), width: 30),
                ],
              ),
              BarChartGroupData(
                x: 1,
                barRods: [
                  BarChartRodData(toY: 60, color: Color(0xffF69700), width: 30),
                ],
              ),
            ],
          ),
      ),
    );
  }
}