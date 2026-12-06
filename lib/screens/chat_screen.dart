import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:video_player/video_player.dart';

import '../format.dart';
import '../models.dart';
import '../scope.dart';
import '../services/cloud.dart';
import '../services/media_store.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/kit.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _text = TextEditingController();
  final _scroll = ScrollController();
  final _recorder = AudioRecorder();
  Timer? _timer;
  int _seconds = 0;
  bool _recording = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToBottom());
  }

  @override
  void dispose() {
    _timer?.cancel();
    _recorder.dispose();
    _text.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _jumpToBottom() {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _sendText() {
    final shop = context.shop;
    final account = shop.currentAccount;
    final value = _text.text.trim();
    if (value.isEmpty || account == null) return;
    shop.sendMessage(
      ChatMessage(
        id: newId('msg'),
        authorId: account.id,
        authorName: account.name,
        text: value,
      ),
    );
    _text.clear();
    HapticFeedback.selectionClick();
    WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToBottom());
  }

  Future<void> _attach(MessageKind kind) async {
    final picker = ImagePicker();
    final s = S(context.urdu);
    try {
      if (kind == MessageKind.image) {
        final file = await picker.pickImage(source: ImageSource.gallery, imageQuality: 88);
        if (file == null) return;
        final saved = await MediaStore.adopt(file.path, file.path.split('.').last);
        await _appendMedia(kind, saved, 0);
      } else if (kind == MessageKind.video) {
        final file = await picker.pickVideo(source: ImageSource.gallery);
        if (file == null) return;
        final saved = await MediaStore.adopt(file.path, 'mp4');
        await _appendMedia(kind, saved, 0);
      }
    } catch (_) {
      if (mounted) shopToast(context, s.t('noResults'), error: true);
    }
  }

  Future<void> _appendMedia(MessageKind kind, String path, int seconds) async {
    final shop = context.shop;
    final account = shop.currentAccount;
    if (account == null) return;
    setState(() => _busy = true);
    var finalPath = path;
    if (Cloud.ready) {
      try {
        final bytes = await File(path).readAsBytes();
        finalPath = await Cloud.uploadMedia(path, bytes, path.split('.').last);
      } catch (_) {}
    }
    shop.sendMessage(
      ChatMessage(
        id: newId('msg'),
        authorId: account.id,
        authorName: account.name,
        kind: kind,
        mediaPath: finalPath,
        seconds: seconds,
      ),
    );
    if (mounted) {
      setState(() => _busy = false);
      WidgetsBinding.instance.addPostFrameCallback((_) => _jumpToBottom());
    }
  }

  Future<void> _toggleRecording() async {
    final s = S(context.urdu);
    if (_recording) {
      _timer?.cancel();
      final path = await _recorder.stop();
      setState(() {
        _recording = false;
        _busy = true;
      });
      if (path != null) {
        final saved = await MediaStore.adopt(path, 'm4a');
        await _appendMedia(MessageKind.audio, saved, _seconds);
      }
      setState(() => _busy = false);
      return;
    }
    try {
      if (!await _recorder.hasPermission()) {
        if (mounted) shopToast(context, s.t('cameraPermission'), error: true, icon: Icons.mic_none_rounded);
        return;
      }
      final dir = await getTemporaryDirectory();
      final path = '${dir.path}/shopos_voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
      HapticFeedback.mediumImpact();
      setState(() {
        _recording = true;
        _seconds = 0;
      });
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _seconds++);
      });
    } catch (_) {
      if (mounted) shopToast(context, s.t('noResults'), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.shop;
    final s = S(shop.urdu);
    final account = shop.currentAccount;
    final messages = shop.messages;
    final wide = MediaQuery.sizeOf(context).width >= 900;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 900),
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(wide ? 4 : 16, 10, wide ? 4 : 16, 6),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: Tok.mint.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: Tok.mint.withValues(alpha: 0.22)),
                    ),
                    child: const Icon(Icons.forum_outlined, size: 15, color: Tok.mint),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(s.t('chat'), style: Ty.display(16, spacing: -0.3, urdu: s.ur)),
                        Text(
                          Cloud.ready ? '${s.t('teamChat')} · ${s.t('connected')}' : s.t('teamChat'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Ty.body(10.5, color: Tok.textFaint, urdu: s.ur),
                        ),
                      ],
                    ),
                  ),
                  if (shop.accounts.length > 1)
                    Row(
                      children: [
                        for (final member in shop.accounts.take(3))
                          Padding(
                            padding: const EdgeInsetsDirectional.only(start: 3),
                            child: AvatarBadge(name: member.name, hue: member.hue, size: 24),
                          ),
                      ],
                    ),
                ],
              ),
            ),
            const Divider(height: 1, color: Tok.line),
            Expanded(
              child: messages.isEmpty
                  ? EmptyState(
                      icon: Icons.forum_outlined,
                      title: s.t('chatEmpty'),
                      body: s.t('chatEmptySub'),
                    )
                  : ListView.builder(
                      controller: _scroll,
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                      itemCount: messages.length,
                      itemBuilder: (context, index) {
                        final message = messages[index];
                        final mine = message.authorId == account?.id;
                        final showDay = index == 0 ||
                            !sameDay(messages[index - 1].createdAt, message.createdAt);
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (showDay)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 12),
                                child: Center(
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withValues(alpha: 0.03),
                                      borderRadius: BorderRadius.circular(99),
                                      border: Border.all(color: Tok.line),
                                    ),
                                    child: Text(
                                      dayHeading(message.createdAt, s.ur),
                                      style: Ty.body(9.5, color: Tok.textFaint),
                                    ),
                                  ),
                                ),
                              ),
                            _MessageBubble(
                              message: message,
                              mine: mine,
                              s: s,
                              onDelete: () => shop.deleteMessage(message.id),
                            ),
                          ],
                        );
                      },
                    ),
            ),
            _Composer(
              controller: _text,
              s: s,
              recording: _recording,
              busy: _busy,
              seconds: _seconds,
              onSend: _sendText,
              onAttach: _attach,
              onRecord: _toggleRecording,
            ),
          ],
        ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.mine,
    required this.s,
    required this.onDelete,
  });

  final ChatMessage message;
  final bool mine;
  final S s;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final bubbleColor = mine ? Tok.brass.withValues(alpha: 0.16) : Colors.white.withValues(alpha: 0.035);
    final border = mine ? Tok.brass.withValues(alpha: 0.28) : Tok.line;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!mine) ...[
            AvatarBadge(name: message.authorName, size: 28, hash: message.authorName.hashCode),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: GestureDetector(
              onLongPress: () => _confirmDelete(context),
              child: Container(
                constraints: const BoxConstraints(maxWidth: 420),
                padding: const EdgeInsets.fromLTRB(12, 9, 12, 8),
                decoration: BoxDecoration(
                  color: bubbleColor,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(14),
                    topRight: const Radius.circular(14),
                    bottomLeft: Radius.circular(mine ? 14 : 4),
                    bottomRight: Radius.circular(mine ? 4 : 14),
                  ),
                  border: Border.all(color: border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (!mine)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          message.authorName,
                          style: Ty.body(10.5, color: Tok.brass, weight: FontWeight.w600),
                        ),
                      ),
                    _content(context),
                    const SizedBox(height: 4),
                    Text(
                      clockLabel(message.createdAt),
                      style: Ty.mono(8.5, color: Tok.textFaint.withValues(alpha: 0.8)),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (mine) const SizedBox(width: 4),
        ],
      ),
    );
  }

  void _confirmDelete(BuildContext context) async {
    final ok = await shopConfirm(
      context,
      title: s.t('deleteMessageQ'),
      confirm: s.t('delete'),
      danger: true,
    );
    if (ok) onDelete();
  }

  Widget _content(BuildContext context) {
    switch (message.kind) {
      case MessageKind.text:
        return Text(
          message.text,
          style: Ty.body(13, color: Tok.text, height: 1.45, urdu: s.ur),
        );
      case MessageKind.image:
        return GestureDetector(
          onTap: () => showShopSheet<void>(
            context,
            maxWidth: 760,
            builder: (c) => SheetFrame(
              title: message.authorName,
              subtitle: timeAgo(message.createdAt, s.ur),
              child: MediaImage(path: message.mediaPath, width: double.infinity, fit: BoxFit.contain, radius: 12),
            ),
          ),
          child: MediaImage(path: message.mediaPath, width: 230, height: 170, radius: 10),
        );
      case MessageKind.video:
        return _VideoAttachment(path: message.mediaPath, s: s);
      case MessageKind.audio:
        return _VoiceAttachment(message: message, mine: mine, s: s);
    }
  }
}

class _VideoAttachment extends StatelessWidget {
  const _VideoAttachment({required this.path, required this.s});

  final String path;
  final S s;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => showShopSheet<void>(
        context,
        maxWidth: 760,
        builder: (c) => SheetFrame(
          title: s.t('video'),
          child: _VideoPlayerView(path: path, s: s),
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 230,
            height: 150,
            decoration: BoxDecoration(
              color: Tok.surfaceHigh,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Tok.line),
            ),
            child: const Icon(Icons.movie_outlined, size: 28, color: Tok.textFaint),
          ),
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.55),
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
            ),
            child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 24),
          ),
        ],
      ),
    );
  }
}

class _VideoPlayerView extends StatefulWidget {
  const _VideoPlayerView({required this.path, required this.s});
  final String path;
  final S s;

  @override
  State<_VideoPlayerView> createState() => _VideoPlayerViewState();
}

class _VideoPlayerViewState extends State<_VideoPlayerView> {
  VideoPlayerController? _controller;
  String? _error;

  @override
  void initState() {
    super.initState();
    final controller = widget.path.startsWith('http')
        ? VideoPlayerController.networkUrl(Uri.parse(widget.path))
        : VideoPlayerController.file(File(widget.path));
    _controller = controller;
    controller.initialize().then((_) {
      if (!mounted) return;
      setState(() {});
      controller.play();
    }).catchError((_) {
      if (mounted) setState(() => _error = widget.s.t('playbackError'));
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    if (_error != null) {
      return EmptyState(icon: Icons.videocam_off_outlined, title: _error!, compact: true);
    }
    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox(
        height: 220,
        child: Center(child: CircularProgressIndicator(color: Tok.brass)),
      );
    }
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: AspectRatio(
        aspectRatio: controller.value.aspectRatio == 0 ? 16 / 9 : controller.value.aspectRatio,
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            VideoPlayer(controller),
            VideoProgressIndicator(controller, allowScrubbing: true, colors: const VideoProgressColors(playedColor: Tok.brass)),
          ],
        ),
      ),
    );
  }
}

class _VoiceAttachment extends StatefulWidget {
  const _VoiceAttachment({required this.message, required this.mine, required this.s});

  final ChatMessage message;
  final bool mine;
  final S s;

  @override
  State<_VoiceAttachment> createState() => _VoiceAttachmentState();
}

class _VoiceAttachmentState extends State<_VoiceAttachment> {
  final _player = AudioPlayer();
  bool _playing = false;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  StreamSubscription<PlayerState>? _stateSub;
  StreamSubscription<Duration>? _posSub;

  @override
  void initState() {
    super.initState();
    _stateSub = _player.playerStateStream.listen((state) {
      if (!mounted) return;
      setState(() => _playing = state.playing);
      if (state.processingState == ProcessingState.completed) {
        _player.seek(Duration.zero);
        _player.pause();
      }
    });
    _posSub = _player.positionStream.listen((pos) {
      if (mounted) setState(() => _position = pos);
    });
  }

  @override
  void dispose() {
    _stateSub?.cancel();
    _posSub?.cancel();
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_playing) {
      await _player.pause();
      return;
    }
    try {
      if (_duration == Duration.zero) {
        if (widget.message.mediaPath.startsWith('http')) {
          final d = await _player.setUrl(widget.message.mediaPath);
          _duration = d ?? Duration.zero;
        } else {
          final d = await _player.setFilePath(widget.message.mediaPath);
          _duration = d ?? Duration.zero;
        }
      }
      await _player.play();
    } catch (_) {
      if (mounted) shopToast(context, widget.s.t('playbackError'), error: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = _duration.inMilliseconds == 0
        ? widget.message.seconds
        : _duration.inSeconds;
    final progress = total <= 0 ? 0.0 : (_position.inSeconds / total).clamp(0.0, 1.0);

    return SizedBox(
      width: 210,
      child: Row(
        children: [
          Material(
            color: (widget.mine ? Tok.brass : Tok.mint).withValues(alpha: 0.18),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: _toggle,
              child: SizedBox(
                width: 36,
                height: 36,
                child: Icon(
                  _playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  size: 19,
                  color: widget.mine ? Tok.brassBright : Tok.mint,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    for (var i = 0; i < 18; i++)
                      Expanded(
                        child: Container(
                          margin: const EdgeInsets.only(right: 2),
                          height: 10 + ((i * 37) % 11),
                          decoration: BoxDecoration(
                            color: i / 18 <= progress
                                ? (widget.mine ? Tok.brass : Tok.mint)
                                : Tok.lineStrong,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  durationLabel(total),
                  style: Ty.mono(9, color: Tok.textFaint),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.s,
    required this.recording,
    required this.busy,
    required this.seconds,
    required this.onSend,
    required this.onAttach,
    required this.onRecord,
  });

  final TextEditingController controller;
  final S s;
  final bool recording;
  final bool busy;
  final int seconds;
  final VoidCallback onSend;
  final ValueChanged<MessageKind> onAttach;
  final VoidCallback onRecord;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Tok.line)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            if (recording)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const PulsingDot(),
                    const SizedBox(width: 8),
                    Text(
                      '${s.t('recording')}  ${durationLabel(seconds)}',
                      style: Ty.mono(11.5, color: Tok.coral),
                    ),
                    const Spacer(),
                    Text(s.t('releaseToSend'), style: Ty.body(10.5, color: Tok.textFaint)),
                  ],
                ),
              ),
            Row(
              children: [
                IconSquare(
                  icon: recording ? Icons.stop_rounded : Icons.add_rounded,
                  size: 40,
                  onTap: recording
                      ? onRecord
                      : () => showShopSheet<void>(
                            context,
                            maxWidth: 380,
                            builder: (c) => SheetFrame(
                              title: s.t('send'),
                              child: Column(
                                children: [
                                  _attachRow(c, Icons.image_outlined, s.t('photo'), Tok.sky, () {
                                    Navigator.of(c).pop();
                                    onAttach(MessageKind.image);
                                  }),
                                  const SizedBox(height: 8),
                                  _attachRow(c, Icons.movie_outlined, s.t('video'), Tok.lilac, () {
                                    Navigator.of(c).pop();
                                    onAttach(MessageKind.video);
                                  }),
                                  const SizedBox(height: 8),
                                  _attachRow(c, Icons.mic_none_rounded, s.t('voiceNote'), Tok.mint, () {
                                    Navigator.of(c).pop();
                                    onRecord();
                                  }),
                                ],
                              ),
                            ),
                          ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: controller,
                    minLines: 1,
                    maxLines: 4,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => onSend(),
                    style: Ty.body(13.5, color: Tok.text, urdu: s.ur),
                    decoration: InputDecoration(
                      hintText: s.t('messageHint'),
                      hintStyle: Ty.body(12.5, color: Tok.textFaint, urdu: s.ur),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                busy
                    ? const SizedBox(
                        width: 40,
                        height: 40,
                        child: Center(
                          child: SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2, color: Tok.brass),
                          ),
                        ),
                      )
                    : IconSquare(
                        icon: Icons.mic_rounded,
                        size: 40,
                        active: recording,
                        tooltip: s.t('voiceNote'),
                        color: recording ? Tok.coral : null,
                        onTap: onRecord,
                      ),
                const SizedBox(width: 6),
                IconSquare(
                  icon: Icons.send_rounded,
                  size: 40,
                  active: true,
                  tooltip: s.t('send'),
                  onTap: onSend,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _attachRow(BuildContext context, IconData icon, String label, Color accent, VoidCallback onTap) {
    return Panel(
      color: Colors.white.withValues(alpha: 0.025),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 16, color: accent),
          ),
          const SizedBox(width: 11),
          Expanded(child: Text(label, style: Ty.body(13, color: Tok.text, weight: FontWeight.w500))),
          const Icon(Icons.arrow_forward_rounded, size: 15, color: Tok.textFaint),
        ],
      ),
    );
  }
}
