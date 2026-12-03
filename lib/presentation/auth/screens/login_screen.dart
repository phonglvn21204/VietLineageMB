import 'package:flutter/material.dart';
import '../../../shared_ui/constants/app_sizes.dart';
import '../widgets/brand_header.dart';
import '../widgets/login_form.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
    body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: EdgeInsets.all(AppSizes.large),
      child: ConstrainedBox(constraints: BoxConstraints(maxWidth: AppSizes.formMaxWidth),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          BrandHeader(),
          SizedBox(height: AppSizes.section),
          LoginForm(),
        ]),
      ),
    ))),
  );
}
