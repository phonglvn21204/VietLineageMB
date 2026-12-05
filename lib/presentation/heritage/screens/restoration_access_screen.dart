import 'package:flutter/material.dart';

import '../../../application/member_tools/member_tools_controller.dart';
import '../../../domain/models/restoration.dart';
import '../../../shared_ui/constants/app_strings.dart';
import '../../../shared_ui/widgets/feedback_views.dart';
import 'photo_restoration_screen.dart';

class RestorationAccessScreen extends StatefulWidget {
  const RestorationAccessScreen({super.key, required this.tools});

  final MemberToolsController tools;

  @override
  State<RestorationAccessScreen> createState() =>
      _RestorationAccessScreenState();
}

class _RestorationAccessScreenState extends State<RestorationAccessScreen> {
  late final _controller = widget.tools.restoration();
  late Future<RestorationUsage?> _access = _controller.usage();

  @override
  Widget build(BuildContext context) => FutureBuilder<RestorationUsage?>(
        future: _access,
        builder: (context, snapshot) {
          final usage = snapshot.data;
          if (snapshot.connectionState == ConnectionState.done &&
              usage != null) {
            return PhotoRestorationScreen(
                controller: _controller, usage: usage);
          }
          return Scaffold(
            appBar: AppBar(title: const Text(AppStrings.restorePhoto)),
            body: SafeArea(
                child: Center(
                    child: SingleChildScrollView(
              child: snapshot.connectionState != ConnectionState.done
                  ? const LoadingView()
                  : snapshot.hasError
                      ? ErrorRetryView(
                          message: displayError(snapshot.error!),
                          onRetry: () =>
                              setState(() => _access = _controller.usage()))
                      : const EmptyState(
                          message: AppStrings.restorationOwnerOnly),
            ))),
          );
        },
      );
}
