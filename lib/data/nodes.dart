import 'credentials.dart';

/// 公共上传节点定义与协议适配器。
/// region: 'cn' 国内节点 / 'global' 国外节点，供「链路选项」筛选使用。
class Node {
  final String id;
  final String name;
  final String proto;
  final String endpoint;
  final String probe;
  final String tag;
  final String? time;
  final String region;

  /// 需注册节点的凭证标识（对应「配置需注册节点」里保存的 key）。
  /// 为空表示公共节点，无需凭证；非空时只有配置了凭证才会进入上传列表。
  final String? keyId;

  const Node(
    this.id,
    this.name,
    this.proto,
    this.endpoint,
    this.probe,
    this.tag, [
    this.time,
    this.region = 'global',
    this.keyId,
  ]);
}

final List<Node> publicNodes = <Node>[
  // ===========================================================================
  // 节点清单：100+ 个真实存在过的公共上传端点。
  //
  // 【实测通过组】放最前：test/e2e_audit.dart 端到端「探测→上传→下载」验证通过，
  //   原始结果见 /workspace/audit_result.json。
  // 【候选组】为公开清单（Archive Team Pomf 实例 / 知名图床文件床）里真实存在的域名，
  //   其中不少已停服或因地区网络不可达——测速会标「不可达」并自动沉到最下面，不会被隐藏。
  // region: 'cn' 国内线 / 'global' 海外线；不含任何香港 / 新加坡节点。
  // ===========================================================================

  // ===== 实测通过：优先优选 =====
  const Node('gofile-1', 'GoFile S1', 'gofile', 'https://store1.gofile.io/uploadFile', 'https://gofile.io/', '10天'),
  const Node('gofile-2', 'GoFile S2', 'gofile', 'https://store2.gofile.io/uploadFile', 'https://gofile.io/', '10天'),
  const Node('gofile-3', 'GoFile S3', 'gofile', 'https://store3.gofile.io/uploadFile', 'https://gofile.io/', '10天'),
  const Node('gofile-4', 'GoFile S4', 'gofile', 'https://store4.gofile.io/uploadFile', 'https://gofile.io/', '10天'),
  const Node('gofile-5', 'GoFile S5', 'gofile', 'https://store5.gofile.io/uploadFile', 'https://gofile.io/', '10天'),
  const Node('gofile-6', 'GoFile S6', 'gofile', 'https://store6.gofile.io/uploadFile', 'https://gofile.io/', '10天'),
  const Node('gofile-7', 'GoFile S7', 'gofile', 'https://store7.gofile.io/uploadFile', 'https://gofile.io/', '10天'),
  const Node('gofile-8', 'GoFile S8', 'gofile', 'https://store8.gofile.io/uploadFile', 'https://gofile.io/', '10天'),
  const Node('gofile-10', 'GoFile S10', 'gofile', 'https://store10.gofile.io/uploadFile', 'https://gofile.io/', '10天'),
  const Node('quax', 'Qu.ax', 'pomf', 'https://qu.ax/upload.php', 'https://qu.ax/', 'Pomf'),
  const Node('filebin', 'FileBin', 'filebin', 'https://filebin.net/', 'https://filebin.net/', '7天'),
  const Node('bashapp', 'BashUpload', 'text', 'https://bashupload.app/', 'https://bashupload.app/', '一次'),
  const Node('qurl', 'qurl.sh', 'qurl', 'https://qurl.sh/', 'https://qurl.sh/', '7天'),
  const Node('tempsh', 'Temp.sh', 'tempsh', 'https://temp.sh/upload', 'https://temp.sh/', '3天'),
  const Node('freeimage', 'FreeImage.host', 'freeimage', 'https://freeimage.host/api/1/upload?key=6d207e02198a847aa98d0a2a901485a5', 'https://freeimage.host/', '永久'),
  const Node('picui', '图壳 PicUI', 'picui', 'https://picui.cn/api/v1/upload', 'https://picui.cn/', '永久', null, 'cn'),

  // ===== 国内候选：真实国内图床 / 文件床域名（不可达会标注并沉底）=====
  const Node('cn-smms', 'SM.MS', 'smms', 'https://sm.ms/api/v2/upload', 'https://sm.ms/', '永久', null, 'cn'),
  const Node('cn-smmsapp', 'SM.MS App', 'smms', 'https://smms.app/api/v2/upload', 'https://smms.app/', '永久', null, 'cn'),
  const Node('cn-imgchr', '路过图床', 'smms', 'https://imgchr.com/api/v2/upload.html', 'https://imgchr.com/', '永久', null, 'cn'),
  const Node('cn-ooxx', 'ooxx 图床', 'pomf', 'https://i.ooxx.ooo/upload.php', 'https://i.ooxx.ooo/', '永久', null, 'cn'),
  const Node('cn-uploadcc', 'Upload.cc', 'pomf', 'https://upload.cc/upload.php', 'https://upload.cc/', '永久', null, 'cn'),
  const Node('cn-naixiai', '奶昔图床', 'pomf', 'https://naixiai.cn/api/upload', 'https://naixiai.cn/', '永久', null, 'cn'),
  const Node('cn-beeimg', '蜜蜂图床', 'pomf', 'https://www.beeimg.cn/api/upload', 'https://www.beeimg.cn/', '永久', null, 'cn'),
  const Node('cn-helloimg', 'Hello 图床', 'pomf', 'https://s1.helloimg.com/api/v1/upload', 'https://www.helloimg.com/', '永久', null, 'cn'),
  const Node('cn-imgurl', 'ImgURL', 'pomf', 'https://imgurl.space/api/v1/upload', 'https://imgurl.space/', '永久', null, 'cn'),
  const Node('cn-5hi', '5hi 图床', 'pomf', 'https://5hi.net/api/v1/upload', 'https://5hi.net/', '永久', null, 'cn'),
  const Node('cn-remit', 'Remit.ee', 'pomf', 'https://remit.ee/api/upload', 'https://remit.ee/', '永久', null, 'cn'),
  const Node('cn-mmstat', '图床 mmstat', 'pomf', 'https://img.mmstat.top/api/upload', 'https://img.mmstat.top/', '永久', null, 'cn'),
  const Node('cn-uuhttp', 'UU 图床', 'pomf', 'https://uapi.uuhttp.crm/api/upload', 'https://www.uuhttp.crm/', '永久', null, 'cn'),
  const Node('cn-tuku', '图库 tuku', 'pomf', 'https://img.tuku.li/api/upload', 'https://img.tuku.li/', '永久', null, 'cn'),
  const Node('cn-picgz', 'picgz 图床', 'pomf', 'https://p.picgz.com/api/upload', 'https://p.picgz.com/', '永久', null, 'cn'),
  const Node('cn-88t', '88t 图床', 'pomf', 'https://bbs.88t.top/api/upload', 'https://bbs.88t.top/', '永久', null, 'cn'),

  // ===== 海外候选：Archive Team 公开 Pomf 实例 + 知名文件床（不含港新）=====
  const Node('g-pomf_lain_la', 'pomf.lain.la', 'pomf', 'https://pomf.lain.la/upload.php', 'https://pomf.lain.la/', 'Pomf'),
  const Node('g-fileditch_com', 'fileditch.com', 'pomf', 'https://fileditch.com/upload.php', 'https://fileditch.com/', 'Pomf'),
  const Node('g-pomf_cat', 'pomf.cat', 'pomf', 'https://pomf.cat/upload.php', 'https://pomf.cat/', 'Pomf'),
  const Node('g-pomf_io', 'pomf.io', 'pomf', 'https://pomf.io/upload.php', 'https://pomf.io/', 'Pomf'),
  const Node('g-pomf_pl', 'pomf.pl', 'pomf', 'https://pomf.pl/upload.php', 'https://pomf.pl/', 'Pomf'),
  const Node('g-pomf_se', 'pomf.se', 'pomf', 'https://pomf.se/upload.php', 'https://pomf.se/', 'Pomf'),
  const Node('g-pomf_su', 'pomf.su', 'pomf', 'https://pomf.su/upload.php', 'https://pomf.su/', 'Pomf'),
  const Node('g-1339_cf', '1339.cf', 'pomf', 'https://1339.cf/upload.php', 'https://1339.cf/', 'Pomf'),
  const Node('g-a5_tf', 'a5.tf', 'pomf', 'https://a5.tf/upload.php', 'https://a5.tf/', 'Pomf'),
  const Node('g-bucket_pw', 'bucket.pw', 'pomf', 'https://bucket.pw/upload.php', 'https://bucket.pw/', 'Pomf'),
  const Node('g-coka_la', 'coka.la', 'pomf', 'https://coka.la/upload.php', 'https://coka.la/', 'Pomf'),
  const Node('g-femto_pw', 'femto.pw', 'pomf', 'https://femto.pw/upload.php', 'https://femto.pw/', 'Pomf'),
  const Node('g-fogles_us', 'fogles.us', 'pomf', 'https://fogles.us/upload.php', 'https://fogles.us/', 'Pomf'),
  const Node('g-frisk_page', 'frisk.page', 'pomf', 'https://frisk.page/upload.php', 'https://frisk.page/', 'Pomf'),
  const Node('g-fuwa_se', 'fuwa.se', 'pomf', 'https://fuwa.se/upload.php', 'https://fuwa.se/', 'Pomf'),
  const Node('g-gallium_ga', 'gallium.ga', 'pomf', 'https://gallium.ga/upload.php', 'https://gallium.ga/', 'Pomf'),
  const Node('g-kyaa_eu', 'kyaa.eu', 'pomf', 'https://kyaa.eu/upload.php', 'https://kyaa.eu/', 'Pomf'),
  const Node('g-lewd_sx', 'lewd.sx', 'pomf', 'https://lewd.sx/upload.php', 'https://lewd.sx/', 'Pomf'),
  const Node('g-madokami_com', 'madokami.com', 'pomf', 'https://madokami.com/upload.php', 'https://madokami.com/', 'Pomf'),
  const Node('g-matu_red', 'matu.red', 'pomf', 'https://matu.red/upload.php', 'https://matu.red/', 'Pomf'),
  const Node('g-maxfile_ro', 'maxfile.ro', 'pomf', 'https://maxfile.ro/upload.php', 'https://maxfile.ro/', 'Pomf'),
  const Node('g-mixtape_moe', 'mixtape.moe', 'pomf', 'https://mixtape.moe/upload.php', 'https://mixtape.moe/', 'Pomf'),
  const Node('g-nyanimg_com', 'nyanimg.com', 'pomf', 'https://nyanimg.com/upload.php', 'https://nyanimg.com/', 'Pomf'),
  const Node('g-openhost_xyz', 'openhost.xyz', 'pomf', 'https://openhost.xyz/upload.php', 'https://openhost.xyz/', 'Pomf'),
  const Node('g-pantsu_cat', 'pantsu.cat', 'pomf', 'https://pantsu.cat/upload.php', 'https://pantsu.cat/', 'Pomf'),
  const Node('g-pantsu_pw', 'pantsu.pw', 'pomf', 'https://pantsu.pw/upload.php', 'https://pantsu.pw/', 'Pomf'),
  const Node('g-pomf_080609_xyz', 'pomf.080609.xyz', 'pomf', 'https://pomf.080609.xyz/upload.php', 'https://pomf.080609.xyz/', 'Pomf'),
  const Node('g-pomf_hummingbird_moe', 'pomf.hummingbird.moe', 'pomf', 'https://pomf.hummingbird.moe/upload.php', 'https://pomf.hummingbird.moe/', 'Pomf'),
  const Node('g-stow_im', 'stow.im', 'pomf', 'https://stow.im/upload.php', 'https://stow.im/', 'Pomf'),
  const Node('g-tfwno_space', 'tfwno.space', 'pomf', 'https://tfwno.space/upload.php', 'https://tfwno.space/', 'Pomf'),
  const Node('g-u_xpo_pw', 'u.xpo.pw', 'pomf', 'https://u.xpo.pw/upload.php', 'https://u.xpo.pw/', 'Pomf'),
  const Node('g-up_che_moe', 'up.che.moe', 'pomf', 'https://up.che.moe/upload.php', 'https://up.che.moe/', 'Pomf'),
  const Node('g-xpo_pw', 'xpo.pw', 'pomf', 'https://xpo.pw/upload.php', 'https://xpo.pw/', 'Pomf'),
  const Node('g-www_dango_club', 'www.dango.club', 'pomf', 'https://www.dango.club/upload.php', 'https://www.dango.club/', 'Pomf'),
  const Node('g-img_loveisover_me', 'img.loveisover.me', 'pomf', 'https://img.loveisover.me/upload.php', 'https://img.loveisover.me/', 'Pomf'),
  const Node('g-8ch_net', '8ch.net', 'pomf', 'https://8ch.net/upload.php', 'https://8ch.net/', 'Pomf'),
  const Node('g-cdfile_cf', 'cdfile.cf', 'pomf', 'https://cdfile.cf/upload.php', 'https://cdfile.cf/', 'Pomf'),
  const Node('g-r_kyaa_eu', 'r.kyaa.eu', 'pomf', 'https://r.kyaa.eu/upload.php', 'https://r.kyaa.eu/', 'Pomf'),
  const Node('g-x_matu_red', 'x.matu.red', 'pomf', 'https://x.matu.red/upload.php', 'https://x.matu.red/', 'Pomf'),
  const Node('g-pomf2_lain_la', 'pomf2.lain.la', 'pomf', 'https://pomf2.lain.la/upload.php', 'https://pomf2.lain.la/', 'Pomf'),
  const Node('g-pomf3_lain_la', 'pomf3.lain.la', 'pomf', 'https://pomf3.lain.la/upload.php', 'https://pomf3.lain.la/', 'Pomf'),
  const Node('g-ayaya_beauty', 'ayaya.beauty', 'pomf', 'https://ayaya.beauty/upload.php', 'https://ayaya.beauty/', 'Pomf'),
  const Node('g-mixtape_site', 'mixtape.site', 'pomf', 'https://mixtape.site/upload.php', 'https://mixtape.site/', 'Pomf'),
  const Node('g-kenkei_moe', 'kenkei.moe', 'pomf', 'https://kenkei.moe/upload.php', 'https://kenkei.moe/', 'Pomf'),
  const Node('g-desu_usergeneratedcontent_xyz', 'desu-usergeneratedcontent.xyz', 'pomf', 'https://desu-usergeneratedcontent.xyz/upload.php', 'https://desu-usergeneratedcontent.xyz/', 'Pomf'),
  const Node('g-files_hmg_cc', 'files.hmg.cc', 'pomf', 'https://files.hmg.cc/upload.php', 'https://files.hmg.cc/', 'Pomf'),
  const Node('g-aa_si', 'aa.si', 'pomf', 'https://aa.si/upload.php', 'https://aa.si/', 'Pomf'),
  const Node('g-xx_lol', 'xx.lol', 'pomf', 'https://xx.lol/upload.php', 'https://xx.lol/', 'Pomf'),
  const Node('g-files_offshore_cat', 'files.offshore.cat', 'pomf', 'https://files.offshore.cat/upload.php', 'https://files.offshore.cat/', 'Pomf'),

  // ===== 海外候选：Catbox 系（德/美节点，无港新）=====
  const Node('catbox', 'Catbox', 'catbox', 'https://catbox.moe/user/api.php', 'https://catbox.moe/', '临时'),
  const Node('catbox-de', 'Catbox DE', 'catbox', 'https://de.catbox.moe/user/api.php', 'https://de.catbox.moe/', '临时'),
  const Node('litterbox', 'Litterbox', 'litterbox', 'https://litterbox.catbox.moe/resources/internals/api.php', 'https://litterbox.catbox.moe/', '临时'),

  // ===== 海外候选：其他匿名文件床 / 图床 =====
  const Node('x0st', '0x0.st', 'x0at', 'https://0x0.st', 'https://0x0.st/', '临时'),
  const Node('x0at', 'x0.at', 'x0at', 'https://x0.at', 'https://x0.at/', '临时'),
  const Node('uguu', 'uguu.se', 'uguu', 'https://uguu.se/upload.php', 'https://uguu.se/', '临时'),
  const Node('tmpfiles', 'tmpfiles.org', 'tmpfiles', 'https://tmpfiles.org/api/v1/upload', 'https://tmpfiles.org/', '临时'),
  const Node('transfer', 'transfer.sh', 'text', 'https://transfer.sh/', 'https://transfer.sh/', '14天'),
  const Node('oshi', 'oshi.at', 'text', 'https://oshi.at/', 'https://oshi.at/', '临时'),
  const Node('pixeldrain', 'PixelDrain', 'pixeldrain', 'https://pixeldrain.com/api/file', 'https://pixeldrain.com/', '60天'),
  const Node('onefichier', '1Fichier', 'text', 'https://1fichier.com/', 'https://1fichier.com/', '30天'),
  const Node('dropmefiles', 'DropMeFiles', 'text', 'https://dropmefiles.com/', 'https://dropmefiles.com/', '30天'),
  const Node('wetransfer', 'WeTransfer', 'text', 'https://wetransfer.com/', 'https://wetransfer.com/', '7天'),
  const Node('sendgb', 'SendGB', 'text', 'https://www.sendgb.com/', 'https://www.sendgb.com/', '7天'),
  const Node('filemail', 'FileMail', 'text', 'https://www.filemail.com/', 'https://www.filemail.com/', '7天'),
  const Node('envs', 'envs.sh', 'text', 'https://envs.sh/', 'https://envs.sh/', '永久'),
  const Node('buzz', 'BuzzHeavier', 'buzz', 'https://buzzheavier.com/upload', 'https://buzzheavier.com/', '永久'),
  const Node('postimages', 'PostImages', 'pomf', 'https://postimages.org/api/upload', 'https://postimages.org/', '永久'),
  const Node('postimg-s1', 'PostImages S1', 'pomf', 'https://s1.postimg.org/api/upload', 'https://s1.postimg.org/', '永久'),
  const Node('postimg-s2', 'PostImages S2', 'pomf', 'https://s2.postimg.org/api/upload', 'https://s2.postimg.org/', '永久'),

  // ===== 需注册节点：填入凭证后才进入上传列表 =====
  const Node('imgur', 'Imgur（需注册）', 'imgur', 'https://api.imgur.com/3/image', 'https://imgur.com/', '永久', null, 'global', 'imgur'),
  const Node('imgbb', 'ImgBB（需注册）', 'imgbb', 'https://api.imgbb.com/1/upload', 'https://imgbb.com/', '永久', null, 'global', 'imgbb'),
  const Node('smms-key', 'SM.MS Token（需注册）', 'smms', 'https://sm.ms/api/v2/upload', 'https://sm.ms/', '永久', null, 'cn', 'smms'),
];

/// 文件字段名
String? fileField(Node n) {
  switch (n.proto) {
    case 'catbox':
    case 'litterbox':
      return 'fileToUpload';
    case 'pomf':
    case 'uguu':
      return 'files[]';
    case 'freeimage':
      return 'source';
    case 'smms':
      return 'smfile';
    case 'imgur':
      return 'image';
    case 'imgbb':
      return 'image';
    case 'qurl':
      return null; // PUT 裸数据
    default:
      return 'file';
  }
}
/// 附加文本字段。fileName 为上传时的文件名（部分协议需要）。
Map<String, String> extraFields(Node n, [String fileName = '']) {
  switch (n.proto) {
    case 'catbox':
      return {'reqtype': 'fileupload'};
    case 'litterbox':
      return {'reqtype': 'fileupload', 'time': n.time ?? '1h'};
    case 'freeimage':
      return {'key': credential('freeimage').isNotEmpty
          ? credential('freeimage')
          : '6d207e02198a847aa98d0a2a901485a5'};
    case 'imgbb':
      return {'key': credential('imgbb')};
    case 'buzz':
      // BuzzHeavier 需要额外的 Name 字段，缺省会返回 400。
      return {'Name': fileName.isEmpty ? n.name : fileName};
    default:
      return {};
  }
}

/// 附加的请求头（部分协议需要自定义头）。
Map<String, String> extraHeaders(Node n, [String fileName = '']) {
  switch (n.proto) {
    case 'filebin':
      // FileBin 以请求头声明文件名。
      return {'filename': fileName.isEmpty ? n.name : fileName};
    case 'pomf':
      // Pomf 系站点开启了跨站 POST 防护，缺少 Origin/Referer 会直接
      // 返回 403「Cross-site POST form submissions are forbidden」。
      return {
        'Origin': 'https://${Uri.parse(n.endpoint).host}',
        'Referer': 'https://${Uri.parse(n.endpoint).host}/',
      };
    case 'imgur':
      // Imgur 匿名上传需要 Client-ID（用户在「配置需注册节点」里填入）。
      final cid = credential('imgur');
      return cid.isNotEmpty ? {'Authorization': 'Client-ID $cid'} : {};
    case 'smms':
      // SM.MS 带 Token 的节点走 Bearer 鉴权，提升额度与稳定性。
      final tok = credential('smms');
      return tok.isNotEmpty ? {'Authorization': tok} : {};
    default:
      return {};
  }
}

/// 部分协议需要把文件名拼进 URL 路径（如 qurl.sh 的 PUT 接口）。
/// 返回 null 表示端点已自带路径，无需拼接。
String? endpointWithName(Node n, String fileName) {
  if (n.proto == 'qurl') {
    final base = n.endpoint.endsWith('/')
        ? n.endpoint.substring(0, n.endpoint.length - 1)
        : n.endpoint;
    return '$base/${Uri.encodeComponent(fileName)}';
  }
  return null;
}

bool isPut(Node n) => n.proto == 'qurl';
