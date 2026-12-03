import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_theme.dart';
import '../providers/auth_providers.dart';

/// Email 驗證碼登入（F-15）；Supabase 未設定時只顯示說明。
class LoginPage extends ConsumerStatefulWidget {
  const LoginPage({super.key});

  @override
  ConsumerState<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends ConsumerState<LoginPage> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  bool _codeSent = false;
  bool _busy = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final service = ref.read(authServiceProvider);
    if (service == null || !_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await service.sendCode(_email.text.trim());
      if (!mounted) return;
      setState(() => _codeSent = true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('驗證碼已寄出，請檢查 Email')),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('寄送失敗：$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verify() async {
    final service = ref.read(authServiceProvider);
    if (service == null || !_formKey.currentState!.validate()) return;
    setState(() => _busy = true);
    try {
      await service.verifyCode(
        email: _email.text.trim(),
        code: _code.text.trim(),
      );
      ref.invalidate(authSessionProvider);
      if (mounted) context.pop();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('登入失敗：$e')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final service = ref.watch(authServiceProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('登入')),
      body: service == null
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Text(
                  '尚未設定 Supabase。\n'
                  '請以 SUPABASE_URL 與 SUPABASE_PUBLISHABLE_KEY 建置後再登入。',
                  textAlign: TextAlign.center,
                ),
              ),
            )
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AppSpacing.md),
                children: <Widget>[
                  TextFormField(
                    controller: _email,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (value) {
                      final text = value?.trim() ?? '';
                      if (!text.contains('@')) return '請輸入 Email';
                      return null;
                    },
                  ),
                  const SizedBox(height: AppSpacing.md),
                  FilledButton(
                    onPressed: _busy ? null : _sendCode,
                    child: const Text('寄送驗證碼'),
                  ),
                  if (_codeSent) ...<Widget>[
                    const SizedBox(height: AppSpacing.lg),
                    TextFormField(
                      controller: _code,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: '驗證碼'),
                      validator: (value) {
                        if ((value?.trim().length ?? 0) < 6) {
                          return '請輸入 6 位數驗證碼';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: AppSpacing.md),
                    FilledButton(
                      onPressed: _busy ? null : _verify,
                      child: Text(_busy ? '處理中…' : '登入'),
                    ),
                  ],
                ],
              ),
            ),
    );
  }
}
