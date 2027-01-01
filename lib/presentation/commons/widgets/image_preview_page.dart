import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:studio_chance/presentation/commons/status_bar_style.dart';
import 'package:studio_chance/presentation/commons/widgets/confirm_bar.dart';

Future<bool> showImagePreviewPage(BuildContext context, Uint8List bytes) async {
  return await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => _ImagePreviewPage(bytes: bytes),
        ),
      ) ??
      false;
}

class _ImagePreviewPage extends StatelessWidget {
  const _ImagePreviewPage({required this.bytes});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      // 테마와 관계없이 배경이 검다
      value: statusBarStyleOn(Brightness.dark),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Column(
          children: [
            Expanded(
              child: SafeArea(
                bottom: false,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    InteractiveViewer(
                      minScale: 0.5,
                      maxScale: 4.0,
                      child: Center(
                        child: Image.memory(bytes, fit: BoxFit.contain),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            ConfirmBar(
              onCancel: () => Navigator.pop(context, false),
              onConfirm: () => Navigator.pop(context, true),
            ),
          ],
        ),
      ),
    );
  }
}
