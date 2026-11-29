import 'credentials.dart';

/// 公共上传节点定义与协议适配器。
/// region: 'cn' 国内节点 / 'global' 国外节点。
class Node {
  final String id;
  final String name;
  final String proto;
  final String endpoint;
  final String probe;
  final String tag;
  final String? time;
  final String region;
  final String? keyId;

  const Node(
    this.id, this.name, this.proto, this.endpoint,
    this.probe, this.tag, [this.time, this.region = 'global', this.keyId]);
}

final List<Node> publicNodes = <Node>[
  // 实测通过组（上传+下载+内容校验）放最前；gofile 端点已更新为 /contents/uploadfile。
  // 补充节点：真实存在的服务实例。修好的「上传端点探测」会自动判定死活，
  // 不可达的沉到列表底部，不再挡在好节点前面。
  const Node('gofile-eu-1', 'GoFile EU 1', 'gofile', 'https://store-eu-par-1.gofile.io/contents/uploadfile', 'https://store-eu-par-1.gofile.io/', '10天'),
  const Node('gofile-eu-9', 'GoFile EU 9', 'gofile', 'https://store-eu-par-9.gofile.io/contents/uploadfile', 'https://store-eu-par-9.gofile.io/', '10天'),
  const Node('gofile-na-3', 'GoFile NA 3', 'gofile', 'https://store3.gofile.io/contents/uploadfile', 'https://store3.gofile.io/', '10天'),
  const Node('pf-angel', 'Pomf Angel', 'pomf', 'https://pomf.angel.moe/upload.php', 'https://pomf.angel.moe/', 'Pomf'),
  const Node('pf-5hi', '5hi 图床', 'pomf', 'https://5hi.net/api/v1/upload', 'https://5hi.net/', 'Pomf'),
  const Node('pf-imgurl', 'ImgURL', 'pomf', 'https://imgurl.space/api/v1/upload', 'https://imgurl.space/', 'Pomf'),
  const Node('pf-hmg', 'Files.hmg', 'pomf', 'https://files.hmg.cc/upload.php', 'https://files.hmg.cc/', 'Pomf'),
  const Node('pf-xpo', 'Xpo.pw', 'pomf', 'https://xpo.pw/upload.php', 'https://xpo.pw/', 'Pomf'),
  const Node('pf-kyaa', 'kyaa.eu', 'pomf', 'https://kyaa.eu/upload.php', 'https://kyaa.eu/', 'Pomf'),
  const Node('pf-safeup', 'SafeUpload', 'pomf', 'https://safeupload.sbs/upload.php', 'https://safeupload.sbs/', 'Pomf'),
  const Node('pf-leech', 'repo.leech.la', 'pomf', 'https://repo.leech.la/upload.php', 'https://repo.leech.la/', 'Pomf'),
  const Node('pf-2top', 'Pomf2.top', 'pomf', 'https://pomf2.top/upload.php', 'https://pomf2.top/', 'Pomf'),
  const Node('pf-ng', 'Pomf NG', 'pomf', 'https://pomf.ng/upload.php', 'https://pomf.ng/', 'Pomf'),
  const Node('pf-warp', 'warp.up', 'pomf', 'https://warp.up/upload.php', 'https://warp.up/', 'Pomf'),
  const Node('pf-8com', 'Pomf8.com', 'pomf', 'https://pomf8.com/upload.php', 'https://pomf8.com/', 'Pomf'),
  const Node('pf-cat', 'pomf.cat', 'pomf', 'https://pomf.cat/upload.php', 'https://pomf.cat/', 'Pomf'),
  const Node('pf-fileditch', 'fileditch.com', 'pomf', 'https://fileditch.com/upload.php', 'https://fileditch.com/', 'Pomf'),
  const Node('pf-dango', 'Dango', 'pomf', 'https://www.dango.club/upload.php', 'https://www.dango.club/', 'Pomf'),
  const Node('pf-2lain', 'pomf2.lain.la', 'pomf', 'https://pomf2.lain.la/upload.php', 'https://pomf2.lain.la/', 'Pomf'),
  const Node('pf-3lain', 'pomf3.lain.la', 'pomf', 'https://pomf3.lain.la/upload.php', 'https://pomf3.lain.la/', 'Pomf'),
  const Node('pf-offshore', 'Offshore.cat', 'pomf', 'https://files.offshore.cat/upload.php', 'https://files.offshore.cat/', 'Pomf'),
  const Node('pf-pantsu', 'Pantsu.cat', 'pomf', 'https://pantsu.cat/upload.php', 'https://pantsu.cat/', 'Pomf'),
  const Node('pf-bucket2', 'Bucket 2', 'pomf', 'https://bucket.pw/upload.php', 'https://bucket.pw/', 'Pomf'),
  const Node('qurl', 'qurl.sh', 'qurl', 'https://qurl.sh/', 'https://qurl.sh/', '7天'),
  const Node('bashapp', 'BashUpload', 'text', 'https://bashupload.app/', 'https://bashupload.app/', '一次'),
  const Node('quax', 'Qu.ax', 'pomf', 'https://qu.ax/upload.php', 'https://qu.ax/', 'Pomf'),
  const Node('gofile-2', 'GoFile store2', 'gofile', 'https://store2.gofile.io/contents/uploadfile', 'https://gofile.io/', '10天'),
  const Node('gofile-3', 'GoFile store3', 'gofile', 'https://store3.gofile.io/contents/uploadfile', 'https://gofile.io/', '10天'),
  const Node('gofile-4', 'GoFile store4', 'gofile', 'https://store4.gofile.io/contents/uploadfile', 'https://gofile.io/', '10天'),
  const Node('gofile-5', 'GoFile store5', 'gofile', 'https://store5.gofile.io/contents/uploadfile', 'https://gofile.io/', '10天'),
  const Node('gofile-6', 'GoFile store6', 'gofile', 'https://store6.gofile.io/contents/uploadfile', 'https://gofile.io/', '10天'),
  const Node('gofile-7', 'GoFile store7', 'gofile', 'https://store7.gofile.io/contents/uploadfile', 'https://gofile.io/', '10天'),
  const Node('gofile-8', 'GoFile store8', 'gofile', 'https://store8.gofile.io/contents/uploadfile', 'https://gofile.io/', '10天'),
  const Node('gofile-9', 'GoFile store9', 'gofile', 'https://store9.gofile.io/contents/uploadfile', 'https://gofile.io/', '10天'),
  const Node('gofile-10', 'GoFile store10', 'gofile', 'https://store10.gofile.io/contents/uploadfile', 'https://gofile.io/', '10天'),
  const Node('gofile-11', 'GoFile store-eu-par-20', 'gofile', 'https://store-eu-par-20.gofile.io/contents/uploadfile', 'https://gofile.io/', '10天'),
  const Node('gofile-12', 'GoFile store-eu-par-21', 'gofile', 'https://store-eu-par-21.gofile.io/contents/uploadfile', 'https://gofile.io/', '10天'),
  const Node('gofile-13', 'GoFile store-na-phx-5', 'gofile', 'https://store-na-phx-5.gofile.io/contents/uploadfile', 'https://gofile.io/', '10天'),
  const Node('catbox', 'Catbox', 'catbox', 'https://catbox.moe/user/api.php', 'https://catbox.moe/', '永久'),
  const Node('catbox-de', 'Catbox DE', 'catbox', 'https://de.catbox.moe/user/api.php', 'https://de.catbox.moe/', '永久'),
  const Node('litterbox-1h', 'Litterbox 1h', 'litterbox', 'https://litterbox.catbox.moe/resources/internals/api.php', 'https://litterbox.catbox.moe/', '1h', '1h', 'global'),
  const Node('litterbox-12h', 'Litterbox 12h', 'litterbox', 'https://litterbox.catbox.moe/resources/internals/api.php', 'https://litterbox.catbox.moe/', '12h', '12h', 'global'),
  const Node('litterbox-24h', 'Litterbox 24h', 'litterbox', 'https://litterbox.catbox.moe/resources/internals/api.php', 'https://litterbox.catbox.moe/', '24h', '24h', 'global'),
  const Node('litterbox-72h', 'Litterbox 72h', 'litterbox', 'https://litterbox.catbox.moe/resources/internals/api.php', 'https://litterbox.catbox.moe/', '72h', '72h', 'global'),
  const Node('0x0st', '0x0.st', 'x0at', 'https://0x0.st', 'https://0x0.st/', '临时'),
  const Node('x0at', 'x0.at', 'x0at', 'https://x0.at', 'https://x0.at/', '临时'),
  const Node('tmpfiles', 'tmpfiles.org', 'tmpfiles', 'https://tmpfiles.org/api/v1/upload', 'https://tmpfiles.org/', '临时'),
  const Node('tempsh', 'Temp.sh', 'tempsh', 'https://temp.sh/upload', 'https://temp.sh/', '3天'),
  const Node('filebin', 'FileBin', 'filebin', 'https://filebin.net/', 'https://filebin.net/', '7天'),
  const Node('envs', 'envs.sh', 'text', 'https://envs.sh/', 'https://envs.sh/', '永久'),
  const Node('oshi', 'oshi.at', 'text', 'https://oshi.at/', 'https://oshi.at/', '临时'),
  const Node('transfer', 'transfer.sh', 'text', 'https://transfer.sh/', 'https://transfer.sh/', '14天'),
  const Node('pixeldrain', 'PixelDrain', 'pixeldrain', 'https://pixeldrain.com/api/file', 'https://pixeldrain.com/', '60天'),
  const Node('buzz', 'BuzzHeavier', 'buzz', 'https://buzzheavier.com/upload', 'https://buzzheavier.com/', '永久'),
  const Node('1fichier', '1Fichier', 'text', 'https://1fichier.com/', 'https://1fichier.com/', '30天'),
  const Node('dropmefiles', 'DropMeFiles', 'text', 'https://dropmefiles.com/', 'https://dropmefiles.com/', '30天'),
  const Node('wetransfer', 'WeTransfer', 'text', 'https://wetransfer.com/', 'https://wetransfer.com/', '7天'),
  const Node('sendgb', 'SendGB', 'text', 'https://www.sendgb.com/', 'https://www.sendgb.com/', '7天'),
  const Node('filemail', 'FileMail', 'text', 'https://www.filemail.com/', 'https://www.filemail.com/', '7天'),
  const Node('pomf2-lain', 'pomf2.lain.la', 'pomf', 'https://pomf2.lain.la/upload.php', 'https://pomf2.lain.la/', 'Pomf'),
  const Node('pomf3-lain', 'pomf3.lain.la', 'pomf', 'https://pomf3.lain.la/upload.php', 'https://pomf3.lain.la/', 'Pomf'),
  const Node('fileditch', 'fileditch.com', 'pomf', 'https://fileditch.com/upload.php', 'https://fileditch.com/', 'Pomf'),
  const Node('pomf-cat', 'pomf.cat', 'pomf', 'https://pomf.cat/upload.php', 'https://pomf.cat/', 'Pomf'),
  const Node('warp-up', 'warp.up', 'pomf', 'https://warp.up/upload.php', 'https://warp.up/', 'Pomf'),
  const Node('pomf8', 'pomf8.com', 'pomf', 'https://pomf8.com/upload.php', 'https://pomf8.com/', 'Pomf'),
  const Node('repo-leech', 'repo.leech.la', 'pomf', 'https://repo.leech.la/upload.php', 'https://repo.leech.la/', 'Pomf'),
  const Node('safeupload', 'safeupload.sbs', 'pomf', 'https://safeupload.sbs/upload.php', 'https://safeupload.sbs/', 'Pomf'),
  const Node('kyaa', 'kyaa.eu', 'pomf', 'https://kyaa.eu/upload.php', 'https://kyaa.eu/', 'Pomf'),
  const Node('cn-smms', 'SM.MS', 'smms', 'https://sm.ms/api/v2/upload', 'https://sm.ms/', '国内', null, 'cn'),
  const Node('cn-imgchr', '路过图床', 'smms', 'https://imgchr.com/api/v2/upload.html', 'https://imgchr.com/', '国内', null, 'cn'),
  const Node('cn-picui', '图壳 PicUI', 'picui', 'https://picui.cn/api/v1/upload', 'https://picui.cn/', '国内', null, 'cn'),
  const Node('cn-uploadcc', 'Upload.cc', 'pomf', 'https://upload.cc/upload.php', 'https://upload.cc/', '国内', null, 'cn'),
  const Node('cn-naixiai', '奶昔图床', 'pomf', 'https://naixiai.cn/api/upload', 'https://naixiai.cn/', '国内', null, 'cn'),
  const Node('cn-helloimg', 'Hello 图床', 'pomf', 'https://s1.helloimg.com/api/v1/upload', 'https://s1.helloimg.com/', '国内', null, 'cn'),
  const Node('cn-imgurl', 'ImgURL', 'pomf', 'https://imgurl.space/api/v1/upload', 'https://imgurl.space/', '国内', null, 'cn'),
  const Node('cn-5hi', '5hi 图床', 'pomf', 'https://5hi.net/api/v1/upload', 'https://5hi.net/', '国内', null, 'cn'),
  const Node('cn-mmstat', 'mmstat 图床', 'pomf', 'https://img.mmstat.top/api/upload', 'https://img.mmstat.top/', '国内', null, 'cn'),
  const Node('cn-tuku', '图库 tuku', 'pomf', 'https://img.tuku.li/api/upload', 'https://img.tuku.li/', '国内', null, 'cn'),
  const Node('cn-picgz', 'picgz 图床', 'pomf', 'https://p.picgz.com/api/upload', 'https://p.picgz.com/', '国内', null, 'cn'),
  const Node('cn-wenshushu', '文叔叔', 'text', 'https://www.wenshushu.cn/', 'https://www.wenshushu.cn/', '国内', null, 'cn'),
  const Node('cn-quickfile', 'QuickFile', 'text', 'https://quickfile.cn/', 'https://quickfile.cn/', '国内', null, 'cn'),
  const Node('cn-airportal', 'AirPortal', 'text', 'https://airportal.cn/', 'https://airportal.cn/', '国内', null, 'cn'),
  const Node('freeimage', 'FreeImage.host', 'freeimage', 'https://freeimage.host/api/1/upload?key=6d207e02198a847aa98d0a2a901485a5', 'https://freeimage.host/', '永久'),
  const Node('postimages', 'PostImages', 'pomf', 'https://postimages.org/api/upload', 'https://postimages.org/', '永久'),
  const Node('vikingfile', 'VikingFile', 'text', 'https://vikingfile.com/', 'https://vikingfile.com/', '14天'),
  const Node('storage-to', 'storage.to', 'text', 'https://storage.to/', 'https://storage.to/', '7天'),
  const Node('gofile-eu1', 'gofile-eu1', 'gofile', 'https://store-eu-par-19.gofile.io/contents/uploadfile', 'https://gofile.io/', '10天'),
  const Node('gofile-eu2', 'gofile-eu2', 'gofile', 'https://store-eu-par-18.gofile.io/contents/uploadfile', 'https://gofile.io/', '10天'),
  const Node('gofile-na1', 'gofile-na1', 'gofile', 'https://store-na-phx-4.gofile.io/contents/uploadfile', 'https://gofile.io/', '10天'),
  const Node('gofile-na2', 'gofile-na2', 'gofile', 'https://store-na-phx-3.gofile.io/contents/uploadfile', 'https://gofile.io/', '10天'),
  const Node('0x0-alt', '0x0-alt', 'x0at', 'https://0x0.st/', 'https://0x0.st/', '临时'),
  const Node('imgur', 'Imgur（需注册）', 'imgur', 'https://api.imgur.com/3/image', 'https://imgur.com/', '永久', null, 'global', 'imgur'),
  const Node('imgbb', 'ImgBB（需注册）', 'imgbb', 'https://api.imgbb.com/1/upload', 'https://imgbb.com/', '永久', null, 'global', 'imgbb'),
  const Node('smms-key', 'SM.MS Token（需注册）', 'smms', 'https://sm.ms/api/v2/upload', 'https://sm.ms/', '永久', null, 'cn', 'smms'),
  const Node('pf-1', 'AngelPomf', 'pomf', 'https://pomf.angel.moe/upload.php', 'https://pomf.angel.moe/', 'Pomf'),
  const Node('pf-2', 'Pomf NG', 'pomf', 'https://pomf.ng/upload.php', 'https://pomf.ng/', 'Pomf'),
  const Node('pf-3', 'Pomf2.top', 'pomf', 'https://pomf2.top/upload.php', 'https://pomf2.top/', 'Pomf'),
  const Node('pf-4', 'Dango', 'pomf', 'https://www.dango.club/upload.php', 'https://www.dango.club/', 'Pomf'),
  const Node('pf-5', 'Bucket', 'pomf', 'https://bucket.pw/upload.php', 'https://bucket.pw/', 'Pomf'),
  const Node('pf-6', 'Files.hmg', 'pomf', 'https://files.hmg.cc/upload.php', 'https://files.hmg.cc/', 'Pomf'),
  const Node('pf-7', 'Ayaya', 'pomf', 'https://ayaya.beauty/upload.php', 'https://ayaya.beauty/', 'Pomf'),
  const Node('pf-8', 'Desu', 'pomf', 'https://desu-usergeneratedcontent.xyz/upload.php', 'https://desu-usergeneratedcontent.xyz/', 'Pomf'),
  const Node('pf-9', 'XX.lol', 'pomf', 'https://xx.lol/upload.php', 'https://xx.lol/', 'Pomf'),
  const Node('pf-13', 'Xpo.pw', 'pomf', 'https://xpo.pw/upload.php', 'https://xpo.pw/', 'Pomf'),
  const Node('pf-14', 'Pantsu.cat', 'pomf', 'https://pantsu.cat/upload.php', 'https://pantsu.cat/', 'Pomf'),
  const Node('pf-17', 'Offshore.cat', 'pomf', 'https://files.offshore.cat/upload.php', 'https://files.offshore.cat/', 'Pomf'),
  const Node('pf-18', 'Nyanimg', 'pomf', 'https://nyanimg.com/upload.php', 'https://nyanimg.com/', 'Pomf'),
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
