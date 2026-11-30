import 'package:gys_design_system/gys_design_system.dart';
import 'package:material_ui/material_ui.dart';

/// Admin web app: built in a later section. For now it shows the brand
/// splash so the workspace builds and lints cleanly.
void main() => runApp(const AdminPlaceholder());

class AdminPlaceholder extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'GetYourServices Admin',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light(const Locale('en')),
    home: const Scaffold(body: BrandSplash()),
  );
}
