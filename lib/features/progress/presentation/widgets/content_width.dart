import 'package:flutter/widgets.dart';

/// Keeps a page's content at a comfortable width, centred, on tablets and wide
/// browser windows. Backgrounds such as the gradient header still span the
/// whole screen.
class ContentWidth extends StatelessWidget {
  const ContentWidth({
    super.key,
    required this.child,
    this.maxWidth = ContentWidth.pageWidth,
  });

  /// The widest the content of Home and the leaderboard gets.
  static const double pageWidth = 560;

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
