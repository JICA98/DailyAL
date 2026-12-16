import 'package:dailyanimelist/generated/l10n.dart';
import 'package:material_ui/material_ui.dart';

class UnhandledLinkScreen extends StatelessWidget {
  const UnhandledLinkScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Text(
          S.current.Error_Loading_Content,
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
