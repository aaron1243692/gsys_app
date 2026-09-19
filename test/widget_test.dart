import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gsys_app/screens/login_screen.dart';
void main(){testWidgets('student and guardian login choices are available',(tester)async{await tester.pumpWidget(MaterialApp(home:LoginScreen(onLogin:(_){})));expect(find.text('GSYS Mobile'),findsOneWidget);expect(find.text('Student'),findsOneWidget);expect(find.text('Guardian'),findsOneWidget);expect(find.text('Username'),findsOneWidget);expect(find.text('Password'),findsOneWidget);expect(find.byType(FilledButton),findsOneWidget);});}
