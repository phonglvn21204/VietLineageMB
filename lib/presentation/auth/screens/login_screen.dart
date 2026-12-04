import 'package:flutter/material.dart';
import '../../events/widgets/guest_link_entry.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../widgets/brand_header.dart';
import '../widgets/login_form.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
            child: Center(
                child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSizes.large),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppSizes.formMaxWidth),
            child: const Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  BrandHeader(),
                  SizedBox(height: AppSizes.section),
                  Card(
                    child: Padding(
                      padding: EdgeInsets.all(AppSizes.medium),
                      child: LoginForm(),
                    ),
                  ),
                  SizedBox(height: AppSizes.small),
                  GuestLinkEntry(),
                ]),
          ),
        ))),
      );
}
