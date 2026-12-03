import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../application/auth_controller.dart';
import '../../shared_ui/theme.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return Scaffold(body: Center(child: Padding(padding: const EdgeInsets.all(24),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const Icon(Icons.account_tree_outlined, color: AppColors.green, size: 64),
        const Text('VietLineage', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        const SizedBox(height: 16),
        if (auth.status == SessionStatus.restoreFailed) ...[
          Text(auth.error ?? 'Không thể khôi phục phiên.', textAlign: TextAlign.center),
          FilledButton(onPressed: auth.busy ? null : auth.restore, child: const Text('Thử lại')),
          TextButton(onPressed: auth.busy ? null : auth.logout,
            child: const Text('Đăng nhập lại')),
        ] else const CircularProgressIndicator(),
      ]))));
  }
}

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController(), _password = TextEditingController();
  bool _obscure = true;
  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthController>();
    return Scaffold(body: SafeArea(child: Center(child: SingleChildScrollView(
      padding: const EdgeInsets.all(24), child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: Form(key: _form, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Icon(Icons.account_tree_outlined, size: 64, color: AppColors.green),
            const Text('VietLineage', textAlign: TextAlign.center,
              style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: AppColors.green)),
            const Text('Gìn giữ cội nguồn, kết nối thế hệ', textAlign: TextAlign.center),
            const SizedBox(height: 32),
            Text('Đăng nhập', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 16),
            TextFormField(controller: _email, enabled: !auth.busy,
              keyboardType: TextInputType.emailAddress, autofillHints: const [AutofillHints.email],
              decoration: const InputDecoration(labelText: 'Email', prefixIcon: Icon(Icons.email_outlined)),
              validator: (v) => v == null || !v.trim().contains('@') ? 'Nhập email hợp lệ' : null),
            const SizedBox(height: 12),
            TextFormField(controller: _password, enabled: !auth.busy, obscureText: _obscure,
              autofillHints: const [AutofillHints.password],
              decoration: InputDecoration(labelText: 'Mật khẩu', prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(tooltip: 'Hiện/ẩn mật khẩu',
                  onPressed: () => setState(() => _obscure = !_obscure),
                  icon: Icon(_obscure ? Icons.visibility : Icons.visibility_off))),
              validator: (v) => v == null || v.isEmpty ? 'Nhập mật khẩu' : null),
            if (auth.error != null) Padding(padding: const EdgeInsets.only(top: 12),
              child: Text(auth.error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
            if (auth.logoutWarning != null) Text(auth.logoutWarning!),
            const SizedBox(height: 20),
            FilledButton(onPressed: auth.busy ? null : () {
              if (_form.currentState!.validate()) auth.login(_email.text, _password.text);
            }, child: auth.busy ? const SizedBox(width: 20, height: 20,
              child: CircularProgressIndicator(strokeWidth: 2)) : const Text('Đăng nhập')),
          ])),
      ),
    ))));
  }
}
