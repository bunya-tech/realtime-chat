import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:bunya_chat/core/api.dart';
import 'package:bunya_chat/core/store.dart';
import 'package:bunya_chat/main.dart';
import 'package:bunya_chat/screens/chat_screen.dart';
import 'package:bunya_chat/screens/map_screen.dart';

Message m({
  required String id,
  required String dev,
  required String name,
  required String body,
  required int minsAgo,
  String kind = 'text',
  String? url,
  int dur = 0,
}) =>
    Message(
      id: id,
      groupId: 'g1',
      deviceId: dev,
      senderName: name,
      body: body,
      kind: kind,
      mediaUrl: url,
      durationMs: dur,
      createdAt: DateTime.now().subtract(Duration(minutes: minsAgo)),
    );

ThemeData shotTheme() {
  final t = bunyaTheme();
  return t.copyWith(
    textTheme: t.textTheme.apply(fontFamily: 'Cairo'),
    appBarTheme: t.appBarTheme
        .copyWith(titleTextStyle: t.appBarTheme.titleTextStyle?.copyWith(fontFamily: 'Cairo')),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        textStyle: const TextStyle(fontFamily: 'Cairo', fontSize: 16, fontWeight: FontWeight.w700),
      ),
    ),
  );
}

void main() {
  testWidgets('chat screen shot', (tester) async {
    SharedPreferences.setMockInitialValues(
        {'display_name': 'خالد', 'device_id': 'dev1'});
    await Store.load();

    final loader = FontLoader('Cairo')
      ..addFont(rootBundle.load('assets/fonts/Cairo.ttf'));
    await loader.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();

    tester.view.physicalSize = const Size(1080, 2000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final msgs = [
      m(id: '1', dev: 'dev2', name: 'منى', body: 'الاجتماع بكرة الساعة ١١ في المكتب', minsAgo: 42),
      m(id: '2', dev: 'dev2', name: 'منى', body: 'هبعتلك الأجندة قبلها', minsAgo: 41),
      m(id: '3', dev: 'dev1', name: 'خالد', body: 'تمام، أنا هجهز الأرقام', minsAgo: 38),
      m(id: '4', dev: 'dev3', name: 'أحمد', body: '', kind: 'voice', url: 'https://example.com/v.m4a', dur: 14000, minsAgo: 20),
      m(id: '5', dev: 'dev1', name: 'خالد', body: '', kind: 'voice', url: 'https://example.com/v2.m4a', dur: 7000, minsAgo: 12),
      m(id: '6', dev: 'dev2', name: 'منى', body: 'وصلت الرسالة الصوتية، هسمعها دلوقتي', minsAgo: 3),
    ];

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: shotTheme(),
      home: ChatScreen(
        group: Group(
          id: 'g1',
          name: 'فريق بنية',
          inviteCode: 'BNY123',
          createdAt: DateTime.now(),
        ),
        messagesStream: Stream.value(msgs),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
        find.byType(ChatScreen), matchesGoldenFile('shots/chat.png'));
  });

  testWidgets('map screen shot', (tester) async {
    SharedPreferences.setMockInitialValues(
        {'display_name': 'خالد', 'device_id': 'dev1'});
    await Store.load();
    final loader = FontLoader('Cairo')
      ..addFont(rootBundle.load('assets/fonts/Cairo.ttf'));
    await loader.load();
    final icons = FontLoader('MaterialIcons')
      ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
    await icons.load();

    tester.view.physicalSize = const Size(1080, 2000);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(tester.view.reset);

    final now = DateTime.now();
    final locs = [
      MemberLocation(deviceId: 'dev1', displayName: 'خالد', lat: 31.4180, lon: 31.8130, updatedAt: now),
      MemberLocation(deviceId: 'dev2', displayName: 'منى', lat: 31.4205, lon: 31.8175, updatedAt: now),
      MemberLocation(deviceId: 'dev3', displayName: 'أحمد', lat: 31.4152, lon: 31.8092, updatedAt: now),
    ];

    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: shotTheme(),
      home: MapScreen(
        group: Group(
            id: 'g1',
            name: 'فريق بنية',
            inviteCode: 'BNY123',
            createdAt: DateTime.now()),
        locationsStream: Stream.value(locs),
      ),
    ));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(
        find.byType(MapScreen), matchesGoldenFile('shots/map.png'));
  });
}
