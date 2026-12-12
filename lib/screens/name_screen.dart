import 'package:flutter/material.dart';

import '../core/config.dart';
import '../core/store.dart';
import '../core/theme.dart';
import '../main.dart';

class NameScreen extends StatefulWidget {
  const NameScreen({super.key});

  @override
  State<NameScreen> createState() => _NameScreenState();
}

class _NameScreenState extends State<NameScreen> {
  final _controller = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _controller.text.trim();
    if (name.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('اكتب اسمك الأول')),
      );
      return;
    }
    setState(() => _saving = true);
    await Store.setDisplayName(name);
    if (!mounted) return;
    goHome(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: B.s24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 2),
              Container(
                width: 68,
                height: 68,
                decoration: BoxDecoration(
                  color: B.navy,
                  borderRadius: BorderRadius.circular(B.r24),
                  boxShadow: B.shadow,
                ),
                child: const Icon(Icons.forum_rounded, color: B.paper, size: 32),
              ),
              const SizedBox(height: B.s24),
              Text(AppConfig.appName,
                  style: Theme.of(context).textTheme.displaySmall),
              const SizedBox(height: B.s8),
              Text(
                'اعمل مجموعة، ابعت كود الدعوة، واتكلموا لحظيًا — وانتوا شايفين بعض على الخريطة.',
                style: Theme.of(context)
                    .textTheme
                    .bodyMedium
                    ?.copyWith(color: B.muted, height: 1.7),
              ),
              const SizedBox(height: B.s32),
              TextField(
                controller: _controller,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: 'اسمك',
                  hintText: 'مثال: خالد',
                ),
              ),
              const SizedBox(height: B.s16),
              FilledButton(
                onPressed: _saving ? null : _submit,
                child: _saving
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                    : const Text('يلا نبدأ'),
              ),
              const Spacer(flex: 3),
              Center(
                child: Text('بِنية — أدوات بتشتغل',
                    style: Theme.of(context).textTheme.labelSmall),
              ),
              const SizedBox(height: B.s16),
            ],
          ),
        ),
      ),
    );
  }
}
