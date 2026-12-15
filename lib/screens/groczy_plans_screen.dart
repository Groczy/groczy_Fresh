import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

/// Opens the Groczy plans landing page (web/groczy.html) in a new tab.
/// Use this from any button in the app, e.g. on the home screen:
///   IconButton(
///     icon: const Icon(Icons.local_offer),
///     tooltip: 'Groczy Plans',
///     onPressed: openGroczyPlans,
///   )
Future<void> openGroczyPlans() async {
  final uri = Uri.base.resolve('groczy.html');
  await launchUrl(uri, webOnlyWindowName: '_blank');
}

class GroczyPlansScreen extends StatefulWidget {
  const GroczyPlansScreen({super.key});

  @override
  State<GroczyPlansScreen> createState() => _GroczyPlansScreenState();
}

class _GroczyPlansScreenState extends State<GroczyPlansScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => openGroczyPlans());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Groczy Plans')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.eco, size: 64, color: Colors.green),
            const SizedBox(height: 16),
            const Text(
              'Groczy weekly plans page khul gaya hai.\nAgar nahi khula, neeche wala button dabao.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: openGroczyPlans,
              icon: const Icon(Icons.open_in_new),
              label: const Text('Open Groczy Plans'),
            ),
            TextButton(
              onPressed: () => context.go('/'),
              child: const Text('Back to Home'),
            ),
          ],
        ),
      ),
    );
  }
}
