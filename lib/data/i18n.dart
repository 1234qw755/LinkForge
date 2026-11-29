/// 极简双语：默认中文，可切换英文。所有文案集中在此。
class I18n {
  static bool english = false;

  static String t(String cn, String en) => english ? en : cn;

  // 常用文案
  static String get appName => 'LinkForge';
  static String get settings => t('设置', 'Settings');
  static String get generateLink => t('生成直链', 'Generate Link');
  static String get allNetworks => t('全网 · 免登 · 极速', 'All Networks · No Login · Fast');
  static String get heroTitle => t('一键生成永久直链', 'Generate Permanent Links in One Tap');
  static String get heroSub => t('内置 100+ 个国内外免费分发节点，打开即测速、毫秒级锁定最快链路，让文件分享从未如此简单。',
      '100+ free nodes at home and abroad, auto-tested on open to lock the fastest route — file sharing made simple.');
  static String get heroBtn => t('生成直链', 'Generate Link');
  static String get heroHint => t('点击选择文件 · 自动优选节点 · 即刻出链', 'Select files · Auto best node · Instant links');
  static String get language => t('语言', 'Language');
  static String get coreFeatures => t('核心能力', 'Core Features');
  static String get whyLinkForge => 'WHY LINKFORGE';
  static String get chinese => '中文';
  static String get englishLabel => 'English';
  static String get cancel => t('取消', 'Cancel');
  static String get confirm => t('确定', 'Confirm');
  static String get pause => t('暂停', 'Pause');
  static String get resume => t('继续', 'Resume');
  static String get backgroundContinue => t('后台继续', 'Continue in Background');
  static String get startUpload => t('开始上传', 'Start Upload');
  static String get uploading => t('正在上传', 'Uploading');
  static String get paused => t('已暂停', 'Paused');
  static String get uploadCancelled => t('已取消上传', 'Upload cancelled');
  static String get tapFiles => t('点击选择文件，或选择多个文件', 'Tap to select files, or select multiple');
  static String get anyFormat => t('支持任意格式 · 可多选 · 无大小限制', 'Any format · Multi-select · No size limit');
  static String get uploadNode => t('上传节点（测速后显示延迟 / 不可达）', 'Upload node (latency / unreachable after test)');
  static String get autoSelect => t('自动优选', 'Auto Select');
  static String get autoSelectTesting => t('自动优选（测速中…）', 'Auto Select (testing...)');
  static String get nodesCountSuffix => t(' 个节点 · 打开即测速', ' nodes · testing on open');
  static String get unreachable => t('不可达', 'Unreachable');
  static String get domesticLine => t('国内线', 'Domestic');
  static String get overseasLine => t('海外线', 'Overseas');
  static String get copy => t('复制', 'Copy');
  static String get copyAll => t('复制全部直链', 'Copy All Links');
  static String get copied => t('已复制到剪贴板', 'Copied to clipboard');
  static String get waitProbe => t('请等待测速完成', 'Please wait for the speed test to finish');
  static String get linkGenerated => t('直链生成成功', 'Link Generated');
  static String get uploadFailed => t('上传失败', 'Upload Failed');
  static String get done => t('完成', 'Done');
  static String get tapToView => t(' · 点击查看', ' · Tap to view');
  static String get partial => t('（部分失败）', ' (partial)');
  static String get retryAuto =>
      t('改用自动优选重试', 'Retry with auto-pick');

  // 设置页
  static String get appearance => t('外观', 'Appearance');
  static String get themeMode => t('主题模式', 'Theme Mode');
  static String get light => t('浅色', 'Light');
  static String get dark => t('深色', 'Dark');
  static String get followSystem => t('跟随系统', 'System');
  static String get appLanguage => t('应用语言', 'App Language');
  static String get linkOptions => t('链路选项', 'Link Options');
  static String get nodeFilter => t('优先节点筛选', 'Preferred Node Filter');
  static String get allNodes => t('全部节点', 'All Nodes');
  static String get domesticOnly => t('仅国内节点', 'Domestic Only');
  static String get linkFormat => t('链接格式', 'Link Format');
  static String get nativeLink => t('原生直链', 'Native Link');
  static String get shortLink => t('短链接', 'Short Link');
  static String get localData => t('本地数据', 'Local Data');
  static String get clearCache => t('清除本地缓存', 'Clear Local Cache');
  static String get clearCacheHint => t('仅清除节点延迟探测缓存，不影响其他数据。确定清除吗？',
      'Only clears node latency cache, other data is untouched. Clear now?');
  static String get cacheCleared => t('缓存已清除', 'Cache cleared');
  static String get about => t('关于', 'About');
  static String get aboutLinkForge => t('关于 LinkForge', 'About LinkForge');
  static String get version => t('版本', 'Version');
  static String get checkUpdate => t('检查更新', 'Check for Updates');
  static String get latestVersion => t('当前版本已是最新', 'You are up to date');
  static String get needUpdate => t('你需要更新', 'Update Available');
  static String get latestVersionLabel => t('最新版本号', 'Latest Version');
  static String get updateContent => t('更新内容', 'What\'s New');
  static String get goUpdate => t('前往更新', 'Update Now');
  static String get manualUpdate => t('手动更新', 'Manual Update');
  static String get downloadNow => t('立即下载', 'Download Now');
  static String get later => t('稍后再说', 'Later');
  static String get updateCooldown => t('请稍后再检查（15 分钟内已检查，冷却期 30 分钟）',
      'Please wait before checking again (checked within 15 min, 30 min cooldown)');
  static String get githubRepo => 'GitHub';
  static String get disclaimer => t('免责声明', 'Disclaimer');
  static String get back => t('返回', 'Back');

  // 配置需注册节点
  static String get configNodes => t('配置需注册节点', 'Configure Registered Nodes');
  static String get configNodesIntro => t(
      '部分节点（如 Imgur、ImgBB、SM.MS）需要免费注册后才能拿到 API 凭证。'
      '按下方步骤注册并填入凭证，保存后这些节点会自动加入上传列表，'
      '凭证仅保存在你的手机本地，不会上传到任何服务器。',
      'Some nodes (Imgur, ImgBB, SM.MS) need a free API credential. '
      'Follow the steps below, paste your key and save — the node joins your upload list instantly. '
      'Credentials are stored only on your device.');
  static String get configured => t('已配置', 'Configured');
  static String get notConfigured => t('未配置', 'Not set');
}
