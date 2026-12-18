import 'package:material_ui/material_ui.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// 登录页的 SVG 角色，在输入密码时闭眼。
class LoginMascot extends StatelessWidget {
  const LoginMascot({super.key, required this.eyesClosed, this.eyeOffset});

  final bool eyesClosed;

  /// Moving the eyes is only used by the welcome guide on pointer devices.
  final Offset? eyeOffset;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      width: 240,
      height: 240,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Theme.of(context).colorScheme.surfaceContainerHigh,
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 160),
          child: KeyedSubtree(
            key: ValueKey(eyesClosed),
            child: eyesClosed
                ? SvgPicture.asset(
                    'assets/illustrations/login_mascot_closed.svg',
                    width: 240,
                    height: 240,
                  )
                : eyeOffset == null
                ? SvgPicture.asset(
                    'assets/illustrations/login_mascot.svg',
                    width: 240,
                    height: 240,
                  )
                : Stack(
                    children: [
                      SvgPicture.asset(
                        'assets/illustrations/login_mascot_body.svg',
                        width: 240,
                        height: 240,
                      ),
                      TweenAnimationBuilder<Offset>(
                        tween: Tween(begin: Offset.zero, end: eyeOffset),
                        duration: const Duration(milliseconds: 110),
                        curve: Curves.easeOut,
                        builder: (_, offset, child) =>
                            Transform.translate(offset: offset, child: child),
                        child: SvgPicture.asset(
                          'assets/illustrations/login_mascot_eyes.svg',
                          width: 240,
                          height: 240,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    ),
  );
}
