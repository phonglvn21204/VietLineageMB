import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:vietlineage_mobile/shared_ui/widgets/heritage_bento.dart';

void main() {
  testWidgets('bento adapts to narrow screens and large text', (tester) async {
    var taps = 0;
    Future<void> render(double width, double scale) async {
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(textScaler: TextScaler.linear(scale)),
            child: Scaffold(
              body: SingleChildScrollView(
                child: SizedBox(
                  width: width,
                  child: HeritageBento(
                    children: [
                      HeritageBentoTile(
                        icon: Icons.event,
                        title: 'Sự kiện',
                        description: 'Lịch và hoạt động của dòng họ',
                        onTap: () => taps++,
                      ),
                      HeritageBentoTile(
                        icon: Icons.people,
                        title: 'Gia phả',
                        description: 'Danh sách cây gia phả',
                        onTap: () => taps++,
                        featured: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    await render(400, 1);
    expect(
      tester.getTopLeft(find.text('Sự kiện')).dy,
      tester.getTopLeft(find.text('Gia phả')).dy,
    );
    await render(280, 2);
    expect(
      tester.getTopLeft(find.text('Gia phả')).dy,
      greaterThan(tester.getTopLeft(find.text('Sự kiện')).dy),
    );
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Sự kiện'));
    expect(taps, 1);
  });
}
