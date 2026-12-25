import 'package:cupertino_ui/cupertino_ui.dart';

class SocialSignInButton extends StatelessWidget {
  final VoidCallback onPressed;

  /// 여백을 포함해 48×48로 그린 로고
  final Widget logo;
  final String label;
  final String? fontFamily;
  final Color backgroundColor;
  final Color textColor;
  final Color? borderColor;

  const SocialSignInButton({
    super.key,
    required this.onPressed,
    required this.logo,
    required this.label,
    this.fontFamily,
    required this.backgroundColor,
    required this.textColor,
    this.borderColor,
  });

  @override
  Widget build(BuildContext context) {
    return CupertinoButton(
      padding: EdgeInsetsDirectional.zero,
      minimumSize: Size.zero,
      onPressed: onPressed,
      child: Container(
        height: 48,
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(12),
          border: borderColor != null
              ? Border.all(color: borderColor!, width: 1)
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            logo,
            Text(
              label,
              style: TextStyle(
                color: textColor,
                fontSize: 17,
                fontWeight: FontWeight.w600,
                fontFamily: fontFamily,
                // Google Sans에는 한글이 없다
                fontFamilyFallback: const ['Pretendard'],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
