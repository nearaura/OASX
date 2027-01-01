import 'package:flutter/widgets.dart';
import 'package:oasx/themes/submenu_icon_style.dart';
import 'package:oasx/ui/themes/oasx_glyphs.dart';

// 图标词汇:**Phosphor Regular**(1.5 描边、圆端、几何),选中 / 点亮 / 开启态用同一 骨架的 **Fill**。规范。- 按**角色**命名,不按图形命名:同一个图形可以担几个角色(`regenerate` 和 `refresh` 都是顺时针箭头),一个角色只有一个图形。业务代码只写 `AppIcons.xxx`,不写 `Icons.*`,也不写 `OasxGlyphs.*`。换图形改这里一行;换整套只重生成 [OasxGlyphs]。- 字形来自自建子集字体 `assets/fonts/OasxIcons.ttf`。Phosphor 在网格里留白比 Material 多,字体里已统一放大 10%,所以同一个 `size:` 和 Material 图标占同样 的格子、同样的视觉大小。颜色和尺寸走 `IconTheme` / `OasxColors`。- 新增角色:在下面加一行 `static const foo = OasxGlyphs.barBaz;`(Phosphor 名的 驼峰,`…Fill` 取 Fill),然后在 `app/` 下运行 `python3 tool/make_icon_font.py`。 见 docs/openspec/changes/theme/design.md
abstract final class AppIcons {
  // ── 导航与外壳 ──────────────────────────────────────────────。 见 docs/openspec/changes/theme/design.md
  static const back = OasxGlyphs.arrowLeft;
  static const forward = OasxGlyphs.arrowRight;
  static const close = OasxGlyphs.x;
  static const menu = OasxGlyphs.list;
  static const more = OasxGlyphs.dotsThree;

  // 系统「⋮」菜单(只在引导里指给用户看)。 见 docs/openspec/changes/theme/design.md
  static const moreVertical = OasxGlyphs.dotsThreeVertical;

  // 行尾「进入」、面包屑分隔。 见 docs/openspec/changes/theme/design.md
  static const disclosure = OasxGlyphs.caretRight;
  static const expand = OasxGlyphs.caretDown;
  static const collapse = OasxGlyphs.caretUp;

  // 可切换的选择器:主机、工作区、余额。 见 docs/openspec/changes/theme/design.md
  static const dropdown = OasxGlyphs.caretUpDown;
  static const openExternal = OasxGlyphs.arrowSquareOut;
  static const openLink = OasxGlyphs.arrowUpRight;
  static const openWith = OasxGlyphs.dotsNine;
  static const allFeatures = OasxGlyphs.dotsNine;
  static const browser = OasxGlyphs.browser;
  static const scrollToBottom = OasxGlyphs.arrowDown;
  static const scrollToTop = OasxGlyphs.arrowUp;
  static const sidebar = OasxGlyphs.sidebarSimpleRight;
  static const dragHandle = OasxGlyphs.dotsSixVertical;
  static const reorder = OasxGlyphs.arrowsDownUp;
  static const swap = OasxGlyphs.arrowsLeftRight;

  // 终端方向键、补全面板里的回车提示。 见 docs/openspec/changes/theme/design.md
  static const keyUp = OasxGlyphs.caretUp;
  static const keyDown = OasxGlyphs.caretDown;
  static const keyLeft = OasxGlyphs.caretLeft;
  static const keyRight = OasxGlyphs.caretRight;
  static const enterKey = OasxGlyphs.arrowElbowDownLeft;

  // 翻页(插件轮播):上一页 / 下一页。上一页在从右往左的语言里要镜像着画。 见 docs/openspec/changes/theme/design.md
  static const pagePrevious = OasxGlyphs.caretLeft;
  static const pageNext = OasxGlyphs.caretRight;

  // ── 输入框 ──────────────────────────────────────────────────。 见 docs/openspec/changes/theme/design.md
  static const send = OasxGlyphs.arrowUp;

  // 输入框圆键里的停止(生成、语音):实心方块。 见 docs/openspec/changes/theme/design.md
  static const stopGenerating = OasxGlyphs.stopFill;
  static const voice = OasxGlyphs.microphone;

  // 插话:本轮中途送进去。 见 docs/openspec/changes/theme/design.md
  static const steer = OasxGlyphs.arrowElbowDownRight;

  // 排队:本轮结束后发送。 见 docs/openspec/changes/theme/design.md
  static const queued = OasxGlyphs.clock;

  // 打断:停掉本轮再发。 见 docs/openspec/changes/theme/design.md
  static const interrupt = OasxGlyphs.stopCircle;
  static const camera = OasxGlyphs.camera;
  static const gallery = OasxGlyphs.images;
  static const files = OasxGlyphs.folderOpen;
  static const addImage = OasxGlyphs.image;

  // 「传文件到电脑」 (Remote workspace upload). 见 docs/openspec/changes/theme/design.md
  static const uploadToHost = OasxGlyphs.boxArrowUp;

  // ── 消息操作 ────────────────────────────────────────────────。 见 docs/openspec/changes/theme/design.md
  static const copy = OasxGlyphs.copy;
  static const quote = OasxGlyphs.quotes;
  static const share = OasxGlyphs.export;
  static const qrCode = OasxGlyphs.qrCode;
  static const shareImage = OasxGlyphs.image;

  // 分享面板的另两个去向:文件、文字。 见 docs/openspec/changes/theme/design.md
  static const shareFile = OasxGlyphs.fileText;
  static const shareText = OasxGlyphs.textAlignLeft;

  // 刚生成的链接上的「停止分享」。 见 docs/openspec/changes/theme/design.md
  static const stopSharing = OasxGlyphs.linkBreak;

  // 分享出去的内容已隐藏密钥和个人路径。 见 docs/openspec/changes/theme/design.md
  static const redacted = OasxGlyphs.shieldCheck;

  static const selectText = OasxGlyphs.textT;
  static const fork = OasxGlyphs.gitFork;
  static const regenerate = OasxGlyphs.arrowClockwise;
  static const edit = OasxGlyphs.pencilSimple;
  static const reply = OasxGlyphs.arrowBendUpLeft;

  // 代码、diff 的自动换行开关。 见 docs/openspec/changes/theme/design.md
  static const wrapLines = OasxGlyphs.textWrap;
  static const save = OasxGlyphs.downloadSimple;
  static const preview = OasxGlyphs.eye;

  // 操作完成的回执:已复制、已保存。 见 docs/openspec/changes/theme/design.md
  static const done = OasxGlyphs.check;

  // ── 通用操作 ────────────────────────────────────────────────。 见 docs/openspec/changes/theme/design.md
  static const add = OasxGlyphs.plus;

  // 输入框尾部的「添加这一项」。 见 docs/openspec/changes/theme/design.md
  static const addEntry = OasxGlyphs.plusCircleFill;
  static const increment = OasxGlyphs.plus;
  static const decrement = OasxGlyphs.minus;
  static const remove = OasxGlyphs.minusCircle;
  static const rename = OasxGlyphs.pencilSimpleLine;
  static const delete = OasxGlyphs.trash;

  // 文件已被删掉的占位。 见 docs/openspec/changes/theme/design.md
  static const deleted = OasxGlyphs.trash;

  // 清空输入框。 见 docs/openspec/changes/theme/design.md
  static const clear = OasxGlyphs.xCircleFill;
  static const clearAll = OasxGlyphs.broom;
  static const paste = OasxGlyphs.clipboard;
  static const download = OasxGlyphs.downloadSimple;
  static const refresh = OasxGlyphs.arrowClockwise;
  static const retry = OasxGlyphs.arrowClockwise;
  static const restart = OasxGlyphs.arrowCounterClockwise;
  static const search = OasxGlyphs.magnifyingGlass;
  static const configure = OasxGlyphs.slidersHorizontal;
  static const settings = OasxGlyphs.gearSix;
  static const link = OasxGlyphs.link;
  static const showSecret = OasxGlyphs.eye;
  static const hideSecret = OasxGlyphs.eyeSlash;
  static const newChat = OasxGlyphs.notePencil;
  static const newFolder = OasxGlyphs.folderPlus;
  static const newPost = OasxGlyphs.notePencil;
  static const moveToFolder = OasxGlyphs.folderArrowRight;
  static const multiSelect = OasxGlyphs.checkCircle;
  static const archive = OasxGlyphs.archive;
  static const unarchive = OasxGlyphs.boxArrowUp;
  static const exportLog = OasxGlyphs.archive;
  static const pin = OasxGlyphs.pushPin;
  static const pinActive = OasxGlyphs.pushPinFill;
  static const logout = OasxGlyphs.signOut;
  static const power = OasxGlyphs.power;

  // 行、胶囊里的启动 / 暂停 / 停止:和别的操作一样用描边。 见 docs/openspec/changes/theme/design.md
  static const play = OasxGlyphs.play;
  static const pause = OasxGlyphs.pause;
  static const stop = OasxGlyphs.stop;

  // 回放的播放键:媒体控件按惯例用实心。 见 docs/openspec/changes/theme/design.md
  static const mediaPlay = OasxGlyphs.playFill;
  static const mediaPause = OasxGlyphs.pauseFill;

  // 回放播完后从头再放。 见 docs/openspec/changes/theme/design.md
  static const replay = OasxGlyphs.arrowCounterClockwise;

  // 回放页的「全文」。 见 docs/openspec/changes/theme/design.md
  static const fullText = OasxGlyphs.article;
  static const enterPath = OasxGlyphs.cursorText;
  static const viewConfig = OasxGlyphs.fileText;

  // 拿一条要在终端里跑的命令。 见 docs/openspec/changes/theme/design.md
  static const command = OasxGlyphs.terminalWindow;
  static const fetchModels = OasxGlyphs.cloudArrowDown;
  static const testConnection = OasxGlyphs.broadcast;
  static const markAllRead = OasxGlyphs.checks;
  static const manageFolders = OasxGlyphs.arrowsDownUp;

  // /compact:压缩上下文。 见 docs/openspec/changes/theme/design.md
  static const compact = OasxGlyphs.arrowsInLineVertical;

  // 完成后把思考与工具调用收成一行。 见 docs/openspec/changes/theme/design.md
  static const foldTurns = OasxGlyphs.arrowsInLineVertical;

  // ── 选择与开关(选中 / 开启态用 Fill)────────────────────── 列表里当前选中的那一项。 见 docs/openspec/changes/theme/design.md
  static const selected = OasxGlyphs.check;
  static const allowed = OasxGlyphs.check;
  static const radioOn = OasxGlyphs.checkCircleFill;
  static const radioOff = OasxGlyphs.circle;
  static const checkboxOn = OasxGlyphs.checkSquareFill;
  static const checkboxOff = OasxGlyphs.square;
  static const isDefault = OasxGlyphs.checkCircleFill;
  static const setDefault = OasxGlyphs.checkCircle;
  static const favorite = OasxGlyphs.star;
  static const favoriteActive = OasxGlyphs.starFill;
  static const bookmark = OasxGlyphs.bookmarkSimple;
  static const bookmarkActive = OasxGlyphs.bookmarkSimpleFill;
  static const postLike = OasxGlyphs.heart;
  static const postLikeActive = OasxGlyphs.heartFill;
  static const notifications = OasxGlyphs.bell;
  static const notificationsOn = OasxGlyphs.bellFill;
  static const notificationsOff = OasxGlyphs.bellSlash;

  // ── 状态 ────────────────────────────────────────────────────。 见 docs/openspec/changes/theme/design.md
  static const success = OasxGlyphs.checkCircleFill;
  static const completed = OasxGlyphs.checkCircle;
  static const error = OasxGlyphs.warningCircle;
  static const warning = OasxGlyphs.warning;
  static const info = OasxGlyphs.info;
  static const question = OasxGlyphs.question;
  static const attention = OasxGlyphs.exclamationMark;
  static const caution = OasxGlyphs.warningOctagon;

  // 工具调用等的失败叉(配危险色)。 见 docs/openspec/changes/theme/design.md
  static const failed = OasxGlyphs.x;
  static const stopped = OasxGlyphs.stopCircle;
  static const paused = OasxGlyphs.pauseCircle;
  static const blocked = OasxGlyphs.prohibit;
  static const pending = OasxGlyphs.circle;
  static const inProgress = OasxGlyphs.radioButton;
  static const stepFailed = OasxGlyphs.xCircleFill;
  static const stepSkipped = OasxGlyphs.minusCircle;
  static const loading = OasxGlyphs.hourglass;
  static const waiting = OasxGlyphs.hourglassHigh;
  static const running = OasxGlyphs.lightning;
  static const cannotDisplay = OasxGlyphs.prohibit;
  static const empty = OasxGlyphs.tray;
  static const toConfirm = OasxGlyphs.checkCircle;
  static const allRead = OasxGlyphs.checks;
  static const outputLimit = OasxGlyphs.textAlignLeft;
  static const imageBroken = OasxGlyphs.imageBroken;
  static const noResults = OasxGlyphs.magnifyingGlassX;
  static const noMatches = OasxGlyphs.funnelX;
  static const noFolder = OasxGlyphs.folderSlash;

  // 主机或版本不支持这项能力。 见 docs/openspec/changes/theme/design.md
  static const unsupported = OasxGlyphs.puzzlePieceSlash;
  static const taskBlocked = OasxGlyphs.lockSimple;

  // ── 连接、主机与引擎 ────────────────────────────────────────。 见 docs/openspec/changes/theme/design.md
  static const offline = OasxGlyphs.cloudSlash;
  static const disconnected = OasxGlyphs.linkBreak;
  static const reconnecting = OasxGlyphs.arrowsClockwise;
  static const engine = OasxGlyphs.cpu;
  static const engineStarting = OasxGlyphs.lightning;
  static const autoSwitch = OasxGlyphs.arrowsClockwise;
  static const cloud = OasxGlyphs.cloud;
  static const computer = OasxGlyphs.laptop;
  static const thisPhone = OasxGlyphs.deviceMobile;
  static const sshHost = OasxGlyphs.terminalWindow;
  static const remoteHost = OasxGlyphs.devices;
  static const remoteHosts = OasxGlyphs.devices;
  static const webConsole = OasxGlyphs.globe;
  static const checkUpdate = OasxGlyphs.arrowCircleUp;
  static const autoUpdate = OasxGlyphs.clockClockwise;

  // ── 安全与权限 ──────────────────────────────────────────────。 见 docs/openspec/changes/theme/design.md
  static const lock = OasxGlyphs.lockSimple;
  static const lockActive = OasxGlyphs.lockSimpleFill;
  static const unlock = OasxGlyphs.lockSimpleOpen;

  // 凭据只留在本机。 见 docs/openspec/changes/theme/design.md
  static const localOnly = OasxGlyphs.lockKey;
  static const approval = OasxGlyphs.shieldWarning;
  static const securityWarning = OasxGlyphs.shieldWarning;
  static const permissions = OasxGlyphs.shield;
  static const safeMode = OasxGlyphs.shieldPlus;
  static const verified = OasxGlyphs.shieldCheck;
  static const fingerprint = OasxGlyphs.fingerprint;
  static const apiKey = OasxGlyphs.key;
  static const noApiKey = OasxGlyphs.keySlash;
  static const autoApprove = OasxGlyphs.checks;

  // ── 文件与内容 ──────────────────────────────────────────────。 见 docs/openspec/changes/theme/design.md
  static const folder = OasxGlyphs.folder;

  // 带分组色的实心文件夹(抽屉文件夹、文件列表)。 见 docs/openspec/changes/theme/design.md
  static const folderMark = OasxGlyphs.folderFill;
  static const folderOpen = OasxGlyphs.folderOpen;
  static const workspace = OasxGlyphs.folder;
  static const workspaceGroup = OasxGlyphs.folders;
  static const defaultFolder = OasxGlyphs.folderStar;
  static const sharedStorage = OasxGlyphs.folderUser;
  static const home = OasxGlyphs.house;
  static const phoneStorage = OasxGlyphs.deviceMobile;
  static const downloads = OasxGlyphs.downloadSimple;
  static const document = OasxGlyphs.fileText;
  static const instructions = OasxGlyphs.fileText;
  static const file = OasxGlyphs.file;
  static const fileNew = OasxGlyphs.filePlus;
  static const diff = OasxGlyphs.gitDiff;
  static const pdf = OasxGlyphs.filePdf;
  static const image = OasxGlyphs.image;
  static const videoFile = OasxGlyphs.fileVideo;
  static const video = OasxGlyphs.filmStrip;
  static const audioFile = OasxGlyphs.fileAudio;
  static const audio = OasxGlyphs.musicNote;
  static const zip = OasxGlyphs.fileZip;
  static const slides = OasxGlyphs.slideshow;
  static const spreadsheet = OasxGlyphs.table;
  static const article = OasxGlyphs.article;
  static const plainText = OasxGlyphs.textAlignLeft;
  static const summary = OasxGlyphs.textAlignLeft;
  static const code = OasxGlyphs.code;
  static const diagram = OasxGlyphs.graph;
  static const artifacts = OasxGlyphs.package;
  static const shareBundle = OasxGlyphs.package;

  // 文件还在生成。 见 docs/openspec/changes/theme/design.md
  static const generating = OasxGlyphs.sparkle;

  // ── 图像与视频生成()────────────── ＋ 面板的「生成」磁贴、设置 › 图像与视频。 见 docs/openspec/changes/theme/design.md
  static const generateMedia = OasxGlyphs.magicWand;

  // 模式胶囊、参数弹层:图像 / 视频。 见 docs/openspec/changes/theme/design.md
  static const generateImage = OasxGlyphs.image;
  static const generateVideo = OasxGlyphs.filmStrip;

  // 查看器:「详情」。 见 docs/openspec/changes/theme/design.md
  static const mediaDetails = OasxGlyphs.info;

  // 查看器:变体、编辑、放大。 见 docs/openspec/changes/theme/design.md
  static const mediaVary = OasxGlyphs.stack;
  static const mediaEdit = OasxGlyphs.pencilSimple;
  static const mediaUpscale = OasxGlyphs.arrowsInLineVertical;

  // 权限胶囊:比工作区内修改更宽松。 见 docs/openspec/changes/theme/design.md
  static const permissionRisky = OasxGlyphs.warning;
  static const web = OasxGlyphs.globe;
  static const readText = OasxGlyphs.note;

  // ── 功能 ────────────────────────────────────────────────────。 见 docs/openspec/changes/theme/design.md
  static const terminal = OasxGlyphs.terminalWindow;
  static const plugin = OasxGlyphs.puzzlePiece;
  static const pluginInventory = OasxGlyphs.listBullets;
  static const skill = OasxGlyphs.bookOpen;
  static const model = OasxGlyphs.cpu;
  static const providers = OasxGlyphs.sparkle;

  // 模型列表里的一个模型。 见 docs/openspec/changes/theme/design.md
  static const modelItem = OasxGlyphs.cpu;
  static const subagents = OasxGlyphs.treeStructure;
  static const workflow = OasxGlyphs.flowArrow;
  static const todo = OasxGlyphs.listChecks;
  static const goal = OasxGlyphs.flag;
  static const gameResources = OasxGlyphs.package;

  // 创意工坊: the place itself, and reporting an item there (ui/workshop). 见 docs/openspec/changes/theme/design.md
  static const workshop = OasxGlyphs.package;
  static const report = OasxGlyphs.flag;
  static const plan = OasxGlyphs.mapTrifold;
  static const planMode = OasxGlyphs.mapTrifold;
  static const jobs = OasxGlyphs.clipboardText;
  static const automation = OasxGlyphs.alarm;
  static const recurring = OasxGlyphs.repeat;
  static const scheduled = OasxGlyphs.clock;
  static const time = OasxGlyphs.clock;
  static const timeZone = OasxGlyphs.globe;
  static const commandTimeout = OasxGlyphs.timer;
  static const agentLoop = OasxGlyphs.arrowsClockwise;
  static const webSearch = OasxGlyphs.globeHemisphereWest;
  static const webApp = OasxGlyphs.globe;

  // 酒馆设置 › 省电渲染. 见 docs/openspec/changes/theme/design.md
  static const lowPower = OasxGlyphs.batteryPlus;
  static const mention = OasxGlyphs.at;
  static const translate = OasxGlyphs.translate;
  static const history = OasxGlyphs.clockCounterClockwise;
  static const sessionDetails = OasxGlyphs.chartLineUp;
  static const trajectory = OasxGlyphs.path;
  static const diagnostics = OasxGlyphs.stethoscope;
  static const cordis = OasxGlyphs.squaresFour;

  // Bot 发来的可交互面板。 见 docs/openspec/changes/theme/design.md
  static const panel = OasxGlyphs.squaresFour;
  static const feedback = OasxGlyphs.chatCenteredDots;
  static const tool = OasxGlyphs.wrench;
  static const tip = OasxGlyphs.lightbulb;

  // 伙伴小屋: she now and then asks you to rest with her (companion_page.dart). 见 docs/openspec/changes/theme/design.md
  static const companionInvite = OasxGlyphs.chatTeardropText;

  // 伙伴小屋: her words read aloud (companion_voice.dart). Not the microphone: that is the person's voice. 见 docs/openspec/changes/theme/design.md
  static const companionVoice = OasxGlyphs.musicNote;

  // 朗读: a reply read aloud (speech/read_aloud.dart); also the loudspeaker during a call. 见 docs/openspec/changes/theme/design.md
  static const readAloud = OasxGlyphs.speakerHigh;

  // 语音通话: start a call with the conversation (speech/call/). 见 docs/openspec/changes/theme/design.md
  static const call = OasxGlyphs.phone;

  // 语音通话: hang up. 见 docs/openspec/changes/theme/design.md
  static const hangUp = OasxGlyphs.phoneDisconnect;

  // 语音通话: the call's captions in full (as 回放's 全文). 见 docs/openspec/changes/theme/design.md
  static const callTranscript = OasxGlyphs.article;

  // 语音通话: the microphone is muted. 见 docs/openspec/changes/theme/design.md
  static const micMuted = OasxGlyphs.microphoneSlash;

  // 语音通话: the voice plays at the ear (earpiece), not on the loudspeaker. 见 docs/openspec/changes/theme/design.md
  static const earpiece = OasxGlyphs.ear;

  // 「问 AI」: a question about the app for the agent (ui/common/ask_ai.dart). 见 docs/openspec/changes/theme/design.md
  static const askAi = OasxGlyphs.sparkle;

  // 「给 dsh-go 点个 star」: the project on GitHub (ui/star/). 见 docs/openspec/changes/theme/design.md
  static const starProject = OasxGlyphs.star;
  static const important = OasxGlyphs.sealWarning;
  static const theme = OasxGlyphs.palette;
  static const textSize = OasxGlyphs.textAa;
  static const phoneLayout = OasxGlyphs.deviceMobile;
  static const account = OasxGlyphs.userCircle;
  static const profile = OasxGlyphs.user;
  static const avatar = OasxGlyphs.userFill;
  static const balance = OasxGlyphs.wallet;
  static const shareConfig = OasxGlyphs.export;
  static const chart = OasxGlyphs.chartBar;

  // 设置 › 宠物. 见 docs/openspec/changes/theme/design.md
  static const pet = OasxGlyphs.smiley;

  // 模式 › 酒馆 (role play). 见 docs/openspec/changes/theme/design.md
  static const tavern = OasxGlyphs.bookOpen;
  static const lorebook = OasxGlyphs.globe;
  static const textSpeed = OasxGlyphs.cursorText;
  static const tavernContext = OasxGlyphs.clockCounterClockwise;
  static const tavernReplyLength = OasxGlyphs.textAlignLeft;
  static const tavernTemperature = OasxGlyphs.slidersHorizontal;

  // The drawer's key to 模式. 见 docs/openspec/changes/theme/design.md
  static const modes = OasxGlyphs.stack;

  // 设置 › 隐私与分享. 见 docs/openspec/changes/theme/design.md
  static const privacy = OasxGlyphs.lockKey;

  // ── 手机操控 ────────────────────────────────────────────────。 见 docs/openspec/changes/theme/design.md
  static const phoneControl = OasxGlyphs.handTap;
  static const readScreen = OasxGlyphs.scan;
  static const askFirst = OasxGlyphs.handPalm;
  static const askPerTask = OasxGlyphs.circleHalf;
  static const noConfirm = OasxGlyphs.lightning;
  static const appRules = OasxGlyphs.listChecks;
  static const dndMode = OasxGlyphs.stack;
  static const keepAlive = OasxGlyphs.batteryPlus;
  static const operate = OasxGlyphs.handPointing;
  static const alarmClock = OasxGlyphs.alarm;
  static const returnToApp = OasxGlyphs.arrowBendUpLeft;
  static const backgroundPrompt = OasxGlyphs.bell;
  static const overlayOpacity = OasxGlyphs.slidersHorizontal;
  static const overlayBall = OasxGlyphs.radioButton;
  static const edgeGlow = OasxGlyphs.sparkle;

  // 用系统灵动岛显示: the island at the top of the screen. 见 docs/openspec/changes/theme/design.md
  static const systemIsland = OasxGlyphs.deviceMobile;

  // 解除限制, its 「已解除限制」 tag, and its three rules. 见 docs/openspec/changes/theme/design.md
  static const unlocks = OasxGlyphs.lockSimpleOpen;
  static const unlockSystem = OasxGlyphs.gearSix;
  static const unlockSecrets = OasxGlyphs.key;
  static const unlockOwnApp = OasxGlyphs.browser;

  // 解除限制's confirmation page: what can go wrong, and the disclaimer. 见 docs/openspec/changes/theme/design.md
  static const riskWarning = OasxGlyphs.shieldWarning;

  // ── 系统权限(首次启动的「按功能开启」与 设置 › 系统权限)──────。 见 docs/openspec/changes/theme/design.md
  static const systemAccess = OasxGlyphs.shieldCheck;
  static const fileAccess = OasxGlyphs.folderUser;
  static const accessibility = OasxGlyphs.scan;
  static const overlayPermission = OasxGlyphs.stack;
  static const highPower = OasxGlyphs.lightning;
  static const autostart = OasxGlyphs.power;
  static const backgroundPopUp = OasxGlyphs.boxArrowUp;

  // ── DS Bot 与群聊 ───────────────────────────────────────────。 见 docs/openspec/changes/theme/design.md
  static const bot = OasxGlyphs.robot;
  static const groupChat = OasxGlyphs.chats;
  static const newGroupChat = OasxGlyphs.userPlus;
  static const addMember = OasxGlyphs.userPlus;
  static const removeMember = OasxGlyphs.userMinus;
  static const makeAdmin = OasxGlyphs.crownSimple;
  static const team = OasxGlyphs.usersThree;
  static const conversations = OasxGlyphs.chats;
  static const chat = OasxGlyphs.chatCircle;
  static const announcement = OasxGlyphs.megaphone;
  static const nameTag = OasxGlyphs.identificationBadge;
  static const botRole = OasxGlyphs.briefcase;
  static const color = OasxGlyphs.palette;
  static const today = OasxGlyphs.calendarDot;
  static const lastWeek = OasxGlyphs.calendarDots;
  static const lastMonth = OasxGlyphs.calendar;
  static const fullLog = OasxGlyphs.receipt;
  static const working = OasxGlyphs.hammer;
  static const presetStandard = OasxGlyphs.wrench;
  static const presetMinimal = OasxGlyphs.square;
  static const presetCordis = OasxGlyphs.magicWand;
  static const presetPtc = OasxGlyphs.cards;

  // ── 论坛与社区 ──────────────────────────────────────────────。 见 docs/openspec/changes/theme/design.md
  static const forum = OasxGlyphs.chats;
  static const community = OasxGlyphs.usersFour;
  static const newTopic = OasxGlyphs.chatTeardropText;
  static const moved = OasxGlyphs.folderArrowRight;
  static const invite = OasxGlyphs.userPlus;
  static const reminder = OasxGlyphs.alarm;
  static const reaction = OasxGlyphs.smiley;
  static const badgeEarned = OasxGlyphs.medal;
  static const poll = OasxGlyphs.chartBar;
  static const playVideo = OasxGlyphs.playCircle;
  static const mail = OasxGlyphs.envelopeSimple;
  static const write = OasxGlyphs.notePencil;

  // 接着写: the reply keeps talking (not an arrow, which reads as send). 见 docs/openspec/changes/theme/design.md
  static const continueReply = OasxGlyphs.chatCenteredDots;
  static const featured = OasxGlyphs.sparkle;
  static const bug = OasxGlyphs.bug;
  static const school = OasxGlyphs.graduationCap;
  static const travel = OasxGlyphs.suitcase;
  static const calendar = OasxGlyphs.calendarBlank;

  // 社区里的外部渠道。 见 docs/openspec/changes/theme/design.md
  static const wechat = OasxGlyphs.chatCircleFill;
  static const qq = OasxGlyphs.usersThreeFill;
  static const telegram = OasxGlyphs.paperPlaneRight;
  static const discord = OasxGlyphs.headset;

  // 子菜单行图标的线框 / 半饱满 / 实心三档；其余调用方继续用上面的单档角色。 见 docs/openspec/changes/navigator/design.md
  static final Map<
    IconData,
    ({IconData regular, IconData semiBold, IconData fill})
  >
  _styleVariants = {
    home: (
      regular: OasxGlyphs.house,
      semiBold: OasxGlyphs.houseSemiBold,
      fill: OasxGlyphs.houseFill,
    ),
    refresh: (
      regular: OasxGlyphs.arrowClockwise,
      semiBold: OasxGlyphs.arrowClockwiseSemiBold,
      fill: OasxGlyphs.arrowClockwiseFill,
    ),
    tool: (
      regular: OasxGlyphs.wrench,
      semiBold: OasxGlyphs.wrenchSemiBold,
      fill: OasxGlyphs.wrenchFill,
    ),
    notificationsOn: (
      regular: OasxGlyphs.bellRinging,
      semiBold: OasxGlyphs.bellRingingSemiBold,
      fill: OasxGlyphs.bellRingingFill,
    ),
    notifications: (
      regular: OasxGlyphs.bell,
      semiBold: OasxGlyphs.bellSemiBold,
      fill: OasxGlyphs.bellFill,
    ),
    panel: (
      regular: OasxGlyphs.squaresFour,
      semiBold: OasxGlyphs.squaresFourSemiBold,
      fill: OasxGlyphs.squaresFourFill,
    ),
    plugin: (
      regular: OasxGlyphs.puzzlePiece,
      semiBold: OasxGlyphs.puzzlePieceSemiBold,
      fill: OasxGlyphs.puzzlePieceFill,
    ),
    pluginInventory: (
      regular: OasxGlyphs.listBullets,
      semiBold: OasxGlyphs.listBulletsSemiBold,
      fill: OasxGlyphs.listBulletsFill,
    ),
    feedback: (
      regular: OasxGlyphs.chatCenteredDots,
      semiBold: OasxGlyphs.chatCenteredDotsSemiBold,
      fill: OasxGlyphs.chatCenteredDotsFill,
    ),
    sidebar: (
      regular: OasxGlyphs.sidebarSimpleRight,
      semiBold: OasxGlyphs.sidebarSimpleRightSemiBold,
      fill: OasxGlyphs.sidebarSimpleRightFill,
    ),
    replay: (
      regular: OasxGlyphs.arrowCounterClockwise,
      semiBold: OasxGlyphs.arrowCounterClockwiseSemiBold,
      fill: OasxGlyphs.arrowCounterClockwiseFill,
    ),
    riskWarning: (
      regular: OasxGlyphs.shieldWarning,
      semiBold: OasxGlyphs.shieldWarningSemiBold,
      fill: OasxGlyphs.shieldWarningFill,
    ),
    configure: (
      regular: OasxGlyphs.slidersHorizontal,
      semiBold: OasxGlyphs.slidersHorizontalSemiBold,
      fill: OasxGlyphs.slidersHorizontalFill,
    ),
    theme: (
      regular: OasxGlyphs.palette,
      semiBold: OasxGlyphs.paletteSemiBold,
      fill: OasxGlyphs.paletteFill,
    ),
    link: (
      regular: OasxGlyphs.link,
      semiBold: OasxGlyphs.linkSemiBold,
      fill: OasxGlyphs.linkFill,
    ),
    info: (
      regular: OasxGlyphs.info,
      semiBold: OasxGlyphs.infoSemiBold,
      fill: OasxGlyphs.infoFill,
    ),
    menu: (
      regular: OasxGlyphs.list,
      semiBold: OasxGlyphs.listSemiBold,
      fill: OasxGlyphs.listFill,
    ),
    play: (
      regular: OasxGlyphs.play,
      semiBold: OasxGlyphs.playSemiBold,
      fill: OasxGlyphs.playFill,
    ),
    jobs: (
      regular: OasxGlyphs.clipboardText,
      semiBold: OasxGlyphs.clipboardTextSemiBold,
      fill: OasxGlyphs.clipboardTextFill,
    ),
  };

  static IconData resolve(IconData icon, SubmenuIconStyle style) {
    final variants = _styleVariants[icon];
    if (variants == null) return icon;
    return switch (style) {
      SubmenuIconStyle.none || SubmenuIconStyle.native => icon,
      SubmenuIconStyle.outline => variants.regular,
      SubmenuIconStyle.semiBold => variants.semiBold,
      SubmenuIconStyle.filled => variants.fill,
    };
  }
}
