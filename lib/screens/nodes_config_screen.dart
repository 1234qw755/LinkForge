import 'package:flutter/material.dart';
import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/credentials.dart';
import '../data/i18n.dart';
import '../data/prefs.dart';
import '../theme/app_theme.dart';
import '../widgets/icons.dart';

/// 一个可配置的需注册节点条目。
class _Provider {
  final String key;
  final String name;
  final String subtitle;
  final String signupUrl;
  final List<String> steps;

  const _Provider({
    required this.key,
    required this.name,
    required this.subtitle,
    required this.signupUrl,
    required this.steps,
  });
}

/// 「配置需注册节点」页面：教用户如何免费注册并获取 API 凭证，
/// 填入后立刻保存到本地，并在上传时真正生效。
class NodesConfigScreen extends StatefulWidget {
  const NodesConfigScreen({super.key});

  @override
  State<NodesConfigScreen> createState() => _NodesConfigScreenState();
}

class _NodesConfigScreenState extends State<NodesConfigScreen> {
  final Map<String, TextEditingController> _controllers = {};

  static const List<_Provider> _providers = [
    _Provider(
      key: 'imgur',
      name: 'Imgur',
      subtitle: '海外老牌图床 · 需 Client ID',
      signupUrl: 'https://api.imgur.com/oauth2/addclient',
      steps: [
        '打开注册页，用邮箱注册一个免费 Imgur 账号并登录。',
        '在注册页选择「Anonymous usage without user authorization」。',
        '填写应用名称、邮箱，提交后会得到一串 Client ID。',
        '复制 Client ID 粘贴到下方，保存后 Imgur 节点即可使用。',
      ],
    ),
    _Provider(
      key: 'imgbb',
      name: 'ImgBB',
      subtitle: '海外图床 · 需 API Key',
      signupUrl: 'https://api.imgbb.com/',
      steps: [
        '打开 API 页，点击「Get API key」用邮箱免费注册。',
        '登录后在控制台即可看到你的 API Key。',
        '复制 API Key 粘贴到下方并保存。',
        '保存后 ImgBB 节点（永久保存）就会加入上传列表。',
      ],
    ),
    _Provider(
      key: 'smms',
      name: 'SM.MS',
      subtitle: '国内访问友好 · 需 API Token',
      signupUrl: 'https://sm.ms/home/apitoken',
      steps: [
        '打开 SM.MS，注册并登录免费账号。',
        '进入「API Token」页面，点「Generate Secret Token」生成令牌。',
        '复制生成的 Token 粘贴到下方并保存。',
        '保存后 SM.MS Token 节点额度更高、更稳定。',
      ],
    ),
    _Provider(
      key: 'freeimage',
      name: 'FreeImage.host',
      subtitle: '图床 · 可选自定义 API Key',
      signupUrl: 'https://freeimage.host/page/api',
      steps: [
        '（可选）不填也能用内置公共 Key；注册自己的 Key 额度更高。',
        '打开 API 页，注册登录后复制你的 API Key。',
        '粘贴到下方并保存即可覆盖内置 Key。',
      ],
    ),
  ];

  @override
  void initState() {
    super.initState();
    for (final p in _providers) {
      _controllers[p.key] = TextEditingController(text: credential(p.key));
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  bool _configured(String key) => credential(key).isNotEmpty;

  void _save(_Provider p) {
    final v = _controllers[p.key]!.text;
    setCredential(p.key, v);
    Prefs.setCredentials(nodeCredentials.value);
    setState(() {});
    if (mounted) {
      M3ESnackbar.show(
        context,
        message: v.trim().isEmpty
            ? I18n.t('已清除凭证', 'Credential cleared')
            : I18n.t('已保存，节点已加入上传列表', 'Saved, node is now available'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;

    return AppBackground(
      dark: dark,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          backgroundColor: Colors.transparent,
          elevation: 0,
          leading: IconButton(
            icon: VIcon('back',
                color: dark ? Colors.white : AppColors.onSurface,
                size: 24,
                stroke: 2.2),
            tooltip: I18n.back,
            onPressed: () => Navigator.of(context).pop(),
          ),
          title: Text(
            I18n.configNodes,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: dark ? Colors.white : AppColors.onSurface,
            ),
          ),
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
          children: [
            // 说明卡
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: (dark ? AppColors.darkPrimaryContainer : AppColors.primaryContainer)
                    .withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                I18n.configNodesIntro,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.55,
                  color: dark ? const Color(0xFFEADDFF) : AppColors.onPrimaryContainer,
                ),
              ),
            ),
            const SizedBox(height: 18),
            for (final p in _providers) ...[
              _buildProviderCard(p, dark),
              const SizedBox(height: 16),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildProviderCard(_Provider p, bool dark) {
    final configured = _configured(p.key);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: dark ? AppColors.cardDark : const Color(0xFFF1EAF6),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: dark ? Colors.white : AppColors.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      p.subtitle,
                      style: TextStyle(
                        fontSize: 11,
                        color: dark ? Colors.white70 : AppColors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: configured
                      ? (dark ? AppColors.darkPrimary : AppColors.primary)
                      : (dark ? const Color(0xFF3A2E34) : const Color(0xFFE7E0EC)),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  configured ? I18n.configured : I18n.notConfigured,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: configured
                        ? (dark ? Colors.black : Colors.white)
                        : (dark ? Colors.white70 : AppColors.onSurfaceVariant),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // 教程步骤
          ...p.steps.asMap().entries.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 19,
                      height: 19,
                      margin: const EdgeInsets.only(top: 1, right: 8),
                      decoration: BoxDecoration(
                        color: dark ? AppColors.darkPrimary : AppColors.primary,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Center(
                        child: Text(
                          '${e.key + 1}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: dark ? Colors.black : Colors.white,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        e.value,
                        style: TextStyle(
                          fontSize: 12,
                          height: 1.45,
                          color: dark ? Colors.white70 : AppColors.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
              )),
          const SizedBox(height: 6),
          // 打开注册页
          TextButton.icon(
            onPressed: () => launchUrl(Uri.parse(p.signupUrl),
                mode: LaunchMode.externalApplication),
            icon: VIcon('arrowRightLine',
                color: dark ? AppColors.darkPrimary : AppColors.primary,
                size: 18),
            label: Text(
              I18n.t('打开注册 / 获取页面', 'Open signup / key page'),
              style: TextStyle(
                color: dark ? AppColors.darkPrimary : AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 6),
          // 凭证输入
          TextField(
            controller: _controllers[p.key],
            obscureText: true,
            style: TextStyle(color: dark ? Colors.white : AppColors.onSurface),
            decoration: InputDecoration(
              labelText: I18n.t('粘贴 API Key / Token', 'Paste API Key / Token'),
              filled: true,
              fillColor: dark ? const Color(0xFF2A2433) : Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: M3EButton.filled(
              onPressed: () => _save(p),
              label: Text(I18n.t('保存凭证', 'Save credential')),
            ),
          ),
        ],
      ),
    );
  }
}
