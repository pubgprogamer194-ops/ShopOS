import 'dart:async';
import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

import '../format.dart';
import '../models.dart';
import '../scope.dart';
import '../services/media_store.dart';
import '../strings.dart';
import '../theme.dart';
import '../widgets/kit.dart';

class CctvScreen extends StatefulWidget {
  const CctvScreen({super.key});

  @override
  State<CctvScreen> createState() => _CctvScreenState();
}

class _CctvScreenState extends State<CctvScreen> {
  List<CameraDescription> _cameras = [];
  final Map<int, CameraController> _active = {};
  final Set<int> _starting = {};
  final Set<int> _recording = {};
  final Map<int, DateTime> _recordStart = {};
  Timer? _ticker;
  bool _loading = true;
  String? _error;
  int _storage = 0;

  @override
  void initState() {
    super.initState();
    _loadCameras();
    _refreshStorage();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_recording.isNotEmpty && mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    for (final controller in _active.values) {
      _disposeController(controller);
    }
    super.dispose();
  }

  Future<void> _disposeController(CameraController controller) async {
    try {
      if (controller.value.isRecordingVideo) await controller.stopVideoRecording();
      await controller.dispose();
    } catch (_) {}
  }

  Future<void> _refreshStorage() async {
    final used = await MediaStore.usedBytes();
    if (mounted) setState(() => _storage = used);
  }

  Future<void> _loadCameras() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final cameras = await availableCameras();
      if (!mounted) return;
      setState(() {
        _cameras = cameras;
        _loading = false;
      });
      if (cameras.isNotEmpty && _active.isEmpty) {
        await _activate(0);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = S(context.urdu).t('noCameraFound');
      });
    }
  }

  Future<void> _activate(int index) async {
    if (_active.containsKey(index) || _starting.contains(index)) return;
    setState(() => _starting.add(index));
    try {
      final controller = CameraController(
        _cameras[index],
        ResolutionPreset.medium,
        enableAudio: true,
      );
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _active[index] = controller;
        _starting.remove(index);
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _starting.remove(index));
      shopToast(context, S(context.urdu).t('cameraError'), error: true, icon: Icons.videocam_off_outlined);
    }
  }

  Future<void> _deactivate(int index) async {
    final controller = _active[index];
    if (controller == null) return;
    if (_recording.contains(index)) await _stopRecording(index);
    setState(() => _active.remove(index));
    await _disposeController(controller);
  }

  Future<void> _toggleRecording(int index) async {
    if (_recording.contains(index)) {
      await _stopRecording(index);
    } else {
      await _startRecording(index);
    }
  }

  Future<void> _startRecording(int index) async {
    final controller = _active[index];
    if (controller == null) return;
    final s = S(context.urdu);
    try {
      if (controller.value.isRecordingVideo) return;
      await controller.startVideoRecording();
      HapticFeedback.mediumImpact();
      setState(() {
        _recording.add(index);
        _recordStart[index] = DateTime.now();
      });
      if (mounted) shopToast(context, s.t('recordingLive'), icon: Icons.fiber_manual_record_rounded);
    } catch (_) {
      if (mounted) shopToast(context, s.t('cameraError'), error: true);
    }
  }

  Future<void> _stopRecording(int index) async {
    final controller = _active[index];
    if (controller == null) return;
    final s = S(context.urdu);
    final started = _recordStart[index] ?? DateTime.now();
    try {
      final file = await controller.stopVideoRecording();
      final path = await MediaStore.adopt(file.path, 'mp4');
      final size = await File(path).length();
      final seconds = DateTime.now().difference(started).inSeconds;
      if (mounted) {
        context.shop.addClip(
          Clip(
            id: newId('clip'),
            camera: _cameras[index].name,
            path: path,
            seconds: seconds,
            bytes: size,
            createdAt: DateTime.now(),
          ),
        );
      }
      await _refreshStorage();
      if (mounted) shopToast(context, s.t('clipSaved'), icon: Icons.videocam_outlined);
    } catch (_) {
      if (mounted) shopToast(context, s.t('cameraError'), error: true);
    } finally {
      if (mounted) {
        setState(() {
          _recording.remove(index);
          _recordStart.remove(index);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final shop = context.shop;
    final s = S(shop.urdu);
    final wide = MediaQuery.sizeOf(context).width >= 1050;
    final pad = wide ? 26.0 : 16.0;

    final live = _active.isEmpty
        ? EmptyState(
            icon: Icons.videocam_off_outlined,
            title: _loading ? s.t('scannerReady') : s.t('cameraOff'),
            body: _error ?? (_loading ? null : s.t('cameraPermission')),
            action: GhostButton(
              label: s.t('activate'),
              icon: Icons.videocam_outlined,
              onPressed: _loadCameras,
            ),
          )
        : LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth >= 900 ? 2 : 1;
              final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final entry in _active.entries)
                    SizedBox(
                      width: width,
                      child: _CameraTile(
                        index: entry.key,
                        controller: entry.value,
                        label: _cameras[entry.key].name,
                        recording: _recording.contains(entry.key),
                        seconds: _recording.contains(entry.key)
                            ? DateTime.now().difference(_recordStart[entry.key] ?? DateTime.now()).inSeconds
                            : 0,
                        s: s,
                        onRecord: () => _toggleRecording(entry.key),
                        onStop: () => _deactivate(entry.key),
                      ),
                    ),
                ],
              );
            },
          );

    final camerasPanel = Panel(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            title: s.t('availableCameras'),
            hint: '${_cameras.length} ${s.t('cameraCount')}',
            action: IconSquare(icon: Icons.refresh_rounded, size: 30, onTap: _loadCameras),
          ),
          const SizedBox(height: 10),
          if (_loading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Center(child: CircularProgressIndicator(color: Tok.brass, strokeWidth: 2)),
            )
          else if (_cameras.isEmpty)
            EmptyState(icon: Icons.videocam_off_outlined, title: s.t('noCameraFound'), compact: true)
          else
            for (var i = 0; i < _cameras.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _CameraRow(
                  label: _cameras[i].name,
                  lens: _cameras[i].lensDirection.name,
                  active: _active.containsKey(i),
                  starting: _starting.contains(i),
                  s: s,
                  onToggle: () => _active.containsKey(i) ? _deactivate(i) : _activate(i),
                ),
              ),
          const Divider(height: 20, color: Tok.line),
          Row(
            children: [
              const Icon(Icons.folder_outlined, size: 13, color: Tok.textFaint),
              const SizedBox(width: 6),
              Text(s.t('storage'), style: Ty.body(11, color: Tok.textFaint)),
              const Spacer(),
              Text(bytesLabel(_storage), style: Ty.mono(10.5, color: Tok.textDim)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.timelapse_rounded, size: 13, color: Tok.textFaint),
              const SizedBox(width: 6),
              Text(s.t('recordingMinutes'), style: Ty.body(11, color: Tok.textFaint)),
              const Spacer(),
              Text(s.t('unlimited'), style: Ty.mono(10.5, color: Tok.mint)),
            ],
          ),
        ],
      ),
    );

    final clipsPanel = Panel(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            title: s.t('clips'),
            hint: '${shop.clips.length} ${s.t('items')}',
          ),
          const SizedBox(height: 10),
          if (shop.clips.isEmpty)
            EmptyState(
              icon: Icons.video_library_outlined,
              title: s.t('noClips'),
              body: s.t('noClipsSub'),
              compact: true,
            )
          else
            Column(
              children: [
                for (final clip in shop.clips.take(wide ? 5 : 20))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Panel(
                      color: Colors.white.withValues(alpha: 0.025),
                      padding: const EdgeInsets.fromLTRB(10, 9, 6, 9),
                      onTap: () => _play(clip, s),
                      child: Row(
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: Tok.lilac.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.play_arrow_rounded, size: 16, color: Tok.lilac),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  clip.camera,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Ty.body(11.5, color: Tok.text, weight: FontWeight.w500),
                                ),
                                Text(
                                  '${timeAgo(clip.createdAt, s.ur)} · ${durationLabel(clip.seconds)} · ${bytesLabel(clip.bytes)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Ty.body(9.5, color: Tok.textFaint),
                                ),
                              ],
                            ),
                          ),
                          IconSquare(
                            icon: Icons.delete_outline_rounded,
                            size: 26,
                            onTap: () async {
                              final ok = await shopConfirm(
                                context,
                                title: s.t('deleteClipQ'),
                                confirm: s.t('delete'),
                                danger: true,
                              );
                              if (ok) {
                                await shop.deleteClip(clip.id);
                                await _refreshStorage();
                                if (context.mounted) shopToast(context, s.t('clipDeleted'));
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(pad, 14, pad, 26),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1380),
          child: wide
              ? Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(flex: 7, child: Column(children: [live])),
                    const SizedBox(width: 14),
                    SizedBox(
                      width: 360,
                      child: Column(
                        children: [
                          camerasPanel,
                          const SizedBox(height: 14),
                          clipsPanel,
                        ],
                      ),
                    ),
                  ],
                )
              : Column(
                  children: [
                    live,
                    const SizedBox(height: 14),
                    camerasPanel,
                    const SizedBox(height: 14),
                    clipsPanel,
                  ],
                ),
        ),
      ),
    );
  }

  Future<void> _play(Clip clip, S s) async {
    await showShopSheet<void>(
      context,
      maxWidth: 760,
      builder: (c) => SheetFrame(
        title: clip.camera,
        subtitle: '${dateTimeLabel(clip.createdAt)} · ${durationLabel(clip.seconds)}',
        child: _ClipPlayer(path: clip.path, s: s),
      ),
    );
  }
}

class _CameraTile extends StatelessWidget {
  const _CameraTile({
    required this.index,
    required this.controller,
    required this.label,
    required this.recording,
    required this.seconds,
    required this.s,
    required this.onRecord,
    required this.onStop,
  });

  final int index;
  final CameraController controller;
  final String label;
  final bool recording;
  final int seconds;
  final S s;
  final VoidCallback onRecord;
  final VoidCallback onStop;

  @override
  Widget build(BuildContext context) {
    final ready = controller.value.isInitialized;
    return Panel(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          Stack(
            children: [
              ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(Tok.radius)),
                child: AspectRatio(
                  aspectRatio: ready ? controller.value.aspectRatio : 4 / 3,
                  child: ready
                      ? CameraPreview(controller)
                      : const ColoredBox(
                          color: Tok.bgRaised,
                          child: Center(
                            child: SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Tok.brass),
                            ),
                          ),
                        ),
                ),
              ),
              Positioned(
                top: 9,
                left: 9,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (recording) ...[const PulsingDot(size: 6), const SizedBox(width: 6)],
                      Text(
                        recording ? 'REC ${durationLabel(seconds)}' : s.t('live'),
                        style: Ty.mono(8.5, color: recording ? Tok.coral : Colors.white, spacing: 0.6),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: IconSquare(
                  icon: Icons.close_rounded,
                  size: 28,
                  tooltip: s.t('deactivate'),
                  onTap: onStop,
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 9, 8, 9),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Ty.body(12, color: Tok.text, weight: FontWeight.w500),
                      ),
                      Text(
                        recording ? s.t('recordingLive') : s.t('scannerReady'),
                        style: Ty.body(9.5, color: recording ? Tok.coral : Tok.textFaint),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  height: 34,
                  child: recording
                      ? GhostButton(
                          label: s.t('stopRecording'),
                          icon: Icons.stop_rounded,
                          color: Tok.coral,
                          height: 34,
                          onPressed: onRecord,
                        )
                      : PrimaryButton(
                          label: s.t('startRecording'),
                          icon: Icons.fiber_manual_record_rounded,
                          height: 34,
                          onPressed: ready ? onRecord : null,
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CameraRow extends StatelessWidget {
  const _CameraRow({
    required this.label,
    required this.lens,
    required this.active,
    required this.starting,
    required this.s,
    required this.onToggle,
  });

  final String label;
  final String lens;
  final bool active;
  final bool starting;
  final S s;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Panel(
      color: Colors.white.withValues(alpha: 0.025),
      padding: const EdgeInsets.fromLTRB(11, 8, 8, 8),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: active ? Tok.mint.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.03),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.videocam_outlined,
              size: 14,
              color: active ? Tok.mint : Tok.textFaint,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Ty.body(11.5, color: Tok.text, weight: FontWeight.w500),
                ),
                Text(lens, style: Ty.body(9.5, color: Tok.textFaint)),
              ],
            ),
          ),
          starting
              ? const SizedBox(
                  width: 26,
                  height: 26,
                  child: Center(
                    child: SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Tok.brass),
                    ),
                  ),
                )
              : TextButton(
                  onPressed: onToggle,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 30),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    foregroundColor: active ? Tok.coral : Tok.brass,
                  ),
                  child: Text(
                    active ? s.t('deactivate') : s.t('activate'),
                    style: Ty.body(10.5, color: active ? Tok.coral : Tok.brass, weight: FontWeight.w600),
                  ),
                ),
        ],
      ),
    );
  }
}

class _ClipPlayer extends StatefulWidget {
  const _ClipPlayer({required this.path, required this.s});
  final String path;
  final S s;

  @override
  State<_ClipPlayer> createState() => _ClipPlayerState();
}

class _ClipPlayerState extends State<_ClipPlayer> {
  VideoPlayerController? _controller;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    final controller = VideoPlayerController.file(File(widget.path));
    _controller = controller;
    controller.initialize().then((_) {
      if (!mounted) return;
      setState(() {});
      controller.play();
    }).catchError((_) {
      if (mounted) setState(() => _error = true);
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
    if (_error) return EmptyState(icon: Icons.videocam_off_outlined, title: widget.s.t('playbackError'));
    if (controller == null || !controller.value.isInitialized) {
      return const SizedBox(
        height: 240,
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
            VideoProgressIndicator(
              controller,
              allowScrubbing: true,
              colors: const VideoProgressColors(playedColor: Tok.brass),
            ),
          ],
        ),
      ),
    );
  }
}
