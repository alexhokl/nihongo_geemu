import 'package:material_ui/material_ui.dart';
import 'package:nihongo_geemu/game_state.dart';
import 'package:nihongo_geemu/question_page.dart';
import 'package:nihongo_geemu/study_page.dart';

Route createRoute(GameState gameState) {
    final page = gameState.studyMode
        ? StudyPage(gameState: gameState)
        : QuestionPage(gameState: gameState);
    return PageRouteBuilder(
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        const begin = Offset(1.0, 0.0);
        const end = Offset.zero;
        const curve = Curves.ease;
        var tween = Tween(begin: begin, end: end).chain(CurveTween(curve: curve));
        var offsetAnimation = animation.drive(tween);
        return SlideTransition(
          position: offsetAnimation,
          child: child,
        );
      },
    );
  }


