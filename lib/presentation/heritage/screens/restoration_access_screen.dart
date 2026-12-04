import 'package:flutter/material.dart';

import '../../../application/member_tools/member_tools_controller.dart';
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
  late Future<bool> _access = widget.tools.canRestore();

  @override
  Widget build(BuildContext context) => FutureBuilder<bool>(
        future: _access,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done &&
              snapshot.data == true) {
            return const PhotoRestorationScreen();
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
                          onRetry: () => setState(
                              () => _access = widget.tools.canRestore()))
                      : const EmptyState(
                          message: AppStrings.restorationOwnerOnly),
            ))),
          );
        },
      );
}
