import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:spor_hayat/theme/app_theme.dart';
import 'package:spor_hayat/widgets/charts.dart';
import 'package:spor_hayat/widgets/section_card.dart';

void main() {
  testWidgets('SectionCard ve grafikler çizilir', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.light(),
      home: const Scaffold(
        body: SingleChildScrollView(
          child: Column(children: [
            SectionCard(title: 'Başlık', child: Text('İçerik')),
            LineChart(values: [70, 69.5, 69], labels: ['1.1', '1.2', '1.3'], color: Colors.green),
            BarChart(values: [1, 2, 3], labels: ['a', 'b', 'c'], color: Colors.green),
            LineChart(values: [], labels: [], color: Colors.green),
          ]),
        ),
      ),
    ));
    expect(find.text('Başlık'), findsOneWidget);
    expect(find.text('İçerik'), findsOneWidget);
    expect(find.text('Henüz veri yok'), findsOneWidget);
  });
}
