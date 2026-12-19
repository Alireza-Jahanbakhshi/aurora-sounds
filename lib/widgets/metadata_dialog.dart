import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app/theme.dart';
import '../models/audio_track.dart';
import '../services/lyrics_service.dart';
import '../services/metadata_service.dart';
import 'glass.dart';

class MetadataSaveResult {
  const MetadataSaveResult({required this.warnings});

  final List<String> warnings;
}

class MetadataEditorDialog extends StatefulWidget {
  const MetadataEditorDialog({
    super.key,
    required this.track,
    this.onBeforeWrite,
    this.onAfterWrite,
  });

  final AudioTrack track;
  final Future<void> Function()? onBeforeWrite;
  final Future<void> Function()? onAfterWrite;

  @override
  State<MetadataEditorDialog> createState() => _MetadataEditorDialogState();
}

class _MetadataEditorDialogState extends State<MetadataEditorDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _title;
  late final TextEditingController _artist;
  late final TextEditingController _album;
  late final TextEditingController _albumArtist;
  late final TextEditingController _genre;
  late final TextEditingController _composer;
  late final TextEditingController _language;
  late final TextEditingController _country;
  late final TextEditingController _quality;
  late final TextEditingController _year;
  late final TextEditingController _trackNumber;
  late final TextEditingController _comment;
  late final TextEditingController _lyrics;

  Uint8List? _cover;
  String _coverMime = 'image/jpeg';
  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final track = widget.track;
    _title = TextEditingController(text: track.title);
    _artist = TextEditingController(text: track.artist);
    _album = TextEditingController(text: track.album);
    _albumArtist = TextEditingController(text: track.albumArtist);
    _genre = TextEditingController(text: track.genre);
    _composer = TextEditingController(text: track.composer);
    _language = TextEditingController(text: track.language);
    _country = TextEditingController(text: track.country);
    _quality = TextEditingController(text: track.quality);
    _year = TextEditingController(text: track.year == 0 ? '' : '${track.year}');
    _trackNumber =
        TextEditingController(text: track.track == 0 ? '' : '${track.track}');
    _comment = TextEditingController(text: track.comment);
    _lyrics = TextEditingController(text: track.lyrics);
    _cover = track.albumArt;
    _coverMime = track.coverMime.isEmpty ? 'image/jpeg' : track.coverMime;
  }

  @override
  void dispose() {
    for (final controller in [
      _title,
      _artist,
      _album,
      _albumArtist,
      _genre,
      _composer,
      _language,
      _country,
      _quality,
      _year,
      _trackNumber,
      _comment,
      _lyrics,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _pickCover() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.image,
      allowMultiple: false,
      dialogTitle: 'Choose cover image',
    );
    final path = result?.files.single.path;
    if (path == null) return;

    final bytes = await File(path).readAsBytes();
    if (!mounted) return;
    final lower = path.toLowerCase();
    setState(() {
      _cover = bytes;
      _coverMime = lower.endsWith('.png') ? 'image/png' : 'image/jpeg';
    });
  }

  Future<void> _pickLrc() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['lrc', 'txt'],
      allowMultiple: false,
      dialogTitle: 'Import lyrics file',
    );
    final path = result?.files.single.path;
    if (path == null) return;

    try {
      final text = await LyricsService.readTextFile(File(path));
      if (!mounted) return;
      setState(() => _lyrics.text = text);
    } catch (_) {}
  }

  String? _validateRequired(String? value) {
    if (value == null || value.trim().isEmpty) return 'Required';
    return null;
  }

  String? _validateYear(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final year = int.tryParse(text);
    if (year == null || year < 1000 || year > 2999) return 'Invalid year';
    return null;
  }

  String? _validateTrack(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final number = int.tryParse(text);
    if (number == null || number < 1 || number > 999) return '1 - 999';
    return null;
  }

  Future<void> _save() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) {
      setState(() {
        _error = 'Please fix the highlighted fields before saving.';
      });
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final request = TagWriteRequest(
      title: _title.text,
      artist: _artist.text,
      album: _album.text,
      albumArtist: _albumArtist.text,
      genre: _genre.text,
      composer: _composer.text,
      year: int.tryParse(_year.text.trim()) ?? 0,
      track: int.tryParse(_trackNumber.text.trim()) ?? 0,
      comment: _comment.text,
      lyrics: _lyrics.text,
      language: _language.text,
      country: _country.text,
      quality: _quality.text,
      cover: _cover,
      coverMime: _coverMime,
      coverChanged: !_sameBytes(_cover, widget.track.albumArt),
    );

    MetadataSaveResult? result;
    String? failure;

    try {
      if (widget.onBeforeWrite != null) {
        await widget.onBeforeWrite!();
      }
      final warnings = await MetadataService.write(widget.track.path, request);
      final verified =
          await MetadataService.verify(widget.track.path, request);
      if (!verified) {
        throw MetadataWriteException(
          'The file was written but the new tags could not be verified. '
          'The file may be read-only, on a network/cloud folder, or protected by another program.',
        );
      }
      result = MetadataSaveResult(warnings: warnings);
    } catch (error) {
      failure = error.toString();
    }

    if (widget.onAfterWrite != null) {
      try {
        await widget.onAfterWrite!();
      } catch (_) {}
    }

    if (!mounted) return;
    if (failure != null) {
      setState(() {
        _saving = false;
        _error = failure;
      });
      return;
    }
    Navigator.of(context).pop(result ?? const MetadataSaveResult(warnings: []));
  }

  bool _sameBytes(Uint8List? a, Uint8List? b) {
    if (identical(a, b)) return true;
    if (a == null || b == null || a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _revealInExplorer() {
    if (!Platform.isWindows) return;
    try {
      Process.run('explorer', [
        '/select,',
        MetadataService.nativePath(widget.track.path),
      ]);
    } catch (_) {}
  }

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = duration.inSeconds.remainder(60).toString().padLeft(2, '0');
    final hours = duration.inHours;
    return hours > 0 ? '$hours:$minutes:$seconds' : '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.sizeOf(context).height - 56;
    final track = widget.track;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: GlassPanel(
        width: 920,
        padding: EdgeInsets.zero,
        radius: 22,
        blur: 40,
        backgroundColor: const Color(0xF2131526),
        borderColor: const Color(0x1FFFFFFF),
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxHeight),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 14, 14),
                child: Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: AuroraColors.purple.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: const Icon(
                        Icons.edit_note_rounded,
                        color: AuroraColors.purple,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Edit metadata', style: context.title),
                          Text(
                            track.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.caption,
                          ),
                        ],
                      ),
                    ),
                    GlassIconButton(
                      icon: Icons.close_rounded,
                      size: 34,
                      iconSize: 17,
                      tooltip: 'Close',
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(22, 20, 22, 12),
                  child: Form(
                    key: _formKey,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 190,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: AspectRatio(
                                  aspectRatio: 1,
                                  child: _cover != null
                                      ? Image.memory(
                                          _cover!,
                                          fit: BoxFit.cover,
                                          gaplessPlayback: true,
                                        )
                                      : Container(
                                          decoration: const BoxDecoration(
                                            gradient: LinearGradient(
                                              colors: [
                                                Color(0xFF232744),
                                                Color(0xFF15182B),
                                              ],
                                              begin: Alignment.topLeft,
                                              end: Alignment.bottomRight,
                                            ),
                                          ),
                                          child: const Icon(
                                            Icons.image_outlined,
                                            size: 42,
                                            color: Colors.white24,
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: OutlinedButton.icon(
                                      onPressed: _saving ? null : _pickCover,
                                      icon: const Icon(
                                        Icons.image_outlined,
                                        size: 15,
                                      ),
                                      label: const Text('Change'),
                                      style: OutlinedButton.styleFrom(
                                        foregroundColor: Colors.white,
                                        side: const BorderSide(
                                          color: Color(0x26FFFFFF),
                                        ),
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 10,
                                        ),
                                        textStyle: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(9),
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (_cover != null) ...[
                                    const SizedBox(width: 6),
                                    IconButton(
                                      tooltip: 'Remove cover',
                                      onPressed: _saving
                                          ? null
                                          : () => setState(() => _cover = null),
                                      icon: const Icon(
                                        Icons.delete_outline_rounded,
                                        size: 18,
                                        color: Colors.white54,
                                      ),
                                      style: IconButton.styleFrom(
                                        backgroundColor:
                                            Colors.white.withValues(alpha: 0.05),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(9),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 16),
                              Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.035),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0x0FFFFFFF),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    _InfoRow(
                                      label: 'Format',
                                      value: track.format.isEmpty
                                          ? 'Unknown'
                                          : track.format.toUpperCase(),
                                    ),
                                    _InfoRow(
                                      label: 'Bitrate',
                                      value: track.bitrate > 0
                                          ? '${track.bitrate} kbps'
                                          : '-',
                                    ),
                                    _InfoRow(
                                      label: 'Sample rate',
                                      value: track.sampleRate > 0
                                          ? '${(track.sampleRate / 1000).toStringAsFixed(1)} kHz'
                                          : '-',
                                    ),
                                    _InfoRow(
                                      label: 'Channels',
                                      value: track.channels > 0
                                          ? '${track.channels}'
                                          : '-',
                                    ),
                                    _InfoRow(
                                      label: 'Duration',
                                      value: track.duration > Duration.zero
                                          ? _formatDuration(track.duration)
                                          : '-',
                                      isLast: true,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 22),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const _FormSectionTitle('Basic tags'),
                              _fieldRow([
                                _field(
                                  label: 'Title',
                                  controller: _title,
                                  icon: Icons.music_note_rounded,
                                  validator: _validateRequired,
                                ),
                                _field(
                                  label: 'Artist',
                                  controller: _artist,
                                  icon: Icons.person_outline_rounded,
                                ),
                              ]),
                              const SizedBox(height: 12),
                              _fieldRow([
                                _field(
                                  label: 'Album',
                                  controller: _album,
                                  icon: Icons.album_outlined,
                                ),
                                _field(
                                  label: 'Album artist',
                                  controller: _albumArtist,
                                  icon: Icons.groups_outlined,
                                ),
                              ]),
                              const SizedBox(height: 12),
                              _fieldRow([
                                _field(
                                  label: 'Genre',
                                  controller: _genre,
                                  icon: Icons.category_outlined,
                                ),
                                _field(
                                  label: 'Composer',
                                  controller: _composer,
                                  icon: Icons.edit_outlined,
                                ),
                              ]),
                              const SizedBox(height: 12),
                              _fieldRow([
                                _field(
                                  label: 'Year',
                                  controller: _year,
                                  icon: Icons.calendar_today_outlined,
                                  keyboardType: TextInputType.number,
                                  validator: _validateYear,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(4),
                                  ],
                                ),
                                _field(
                                  label: 'Track number',
                                  controller: _trackNumber,
                                  icon: Icons.numbers_rounded,
                                  keyboardType: TextInputType.number,
                                  validator: _validateTrack,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                    LengthLimitingTextInputFormatter(3),
                                  ],
                                ),
                              ]),
                              const SizedBox(height: 20),
                              const _FormSectionTitle('Additional tags'),
                              _fieldRow([
                                _field(
                                  label: 'Language',
                                  controller: _language,
                                  icon: Icons.language_rounded,
                                ),
                                _field(
                                  label: 'Country',
                                  controller: _country,
                                  icon: Icons.public_rounded,
                                ),
                                _field(
                                  label: 'Quality',
                                  controller: _quality,
                                  icon: Icons.high_quality_outlined,
                                ),
                              ]),
                              const SizedBox(height: 12),
                              _field(
                                label: 'Comment',
                                controller: _comment,
                                icon: Icons.comment_outlined,
                              ),
                              const SizedBox(height: 20),
                              Row(
                                children: [
                                  const _FormSectionTitle('Lyrics'),
                                  const Spacer(),
                                  TextButton.icon(
                                    onPressed: _saving ? null : _pickLrc,
                                    icon: const Icon(
                                      Icons.file_open_outlined,
                                      size: 15,
                                    ),
                                    label: const Text('Import .lrc'),
                                    style: TextButton.styleFrom(
                                      foregroundColor: AuroraColors.cyan,
                                      textStyle: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      minimumSize: const Size(0, 28),
                                    ),
                                  ),
                                ],
                              ),
                              TextField(
                                controller: _lyrics,
                                maxLines: 8,
                                minLines: 5,
                                enabled: !_saving,
                                keyboardType: TextInputType.multiline,
                                style: context.body.copyWith(
                                  fontFamily: 'Consolas',
                                  fontSize: 12.5,
                                  height: 1.55,
                                  color: Colors.white70,
                                ),
                                decoration: const InputDecoration(
                                  hintText:
                                      'Paste lyrics here, or import an .lrc file.\n'
                                      'Timestamps like [00:12.50] enable synced lyrics.',
                                  alignLabelWithHint: true,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(22, 0, 22, 12),
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFF6B6B).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: const Color(0xFFFF6B6B).withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.error_outline_rounded,
                            size: 18,
                            color: Color(0xFFFF8585),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Could not save metadata',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _error!,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  height: 1.4,
                                  color: Color(0xFFFFB4B4),
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Close any program using this file, make sure it is not read-only, then try again.',
                                style: TextStyle(
                                  fontSize: 11,
                                  height: 1.4,
                                  color: Colors.white54,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: _revealInExplorer,
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.white70,
                            textStyle: const TextStyle(fontSize: 11.5),
                            minimumSize: const Size(0, 28),
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          child: const Text('Open folder'),
                        ),
                      ],
                    ),
                  ),
                ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(22, 12, 16, 14),
                child: Row(
                  children: [
                    TextButton.icon(
                      onPressed: _saving ? null : _revealInExplorer,
                      icon: const Icon(Icons.folder_open_rounded, size: 16),
                      label: const Text('Show in folder'),
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white54,
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 6),
                    FilledButton.icon(
                      onPressed: _saving ? null : _save,
                      icon: _saving
                          ? const SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_rounded, size: 17),
                      label: Text(_saving ? 'Saving...' : 'Save changes'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AuroraColors.purple,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 11,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _fieldRow(List<Widget> children) {
    const gap = SizedBox(width: 12);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) gap,
          Expanded(child: children[i]),
        ],
      ],
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    IconData? icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextFormField(
      controller: controller,
      enabled: !_saving,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      validator: validator,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      style: context.body.copyWith(color: Colors.white, fontSize: 13),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon:
            icon == null ? null : Icon(icon, size: 17, color: Colors.white38),
        errorStyle: const TextStyle(fontSize: 10.5, color: Color(0xFFFF8585)),
      ),
    );
  }
}

class _FormSectionTitle extends StatelessWidget {
  const _FormSectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: context.caption.copyWith(
          color: AuroraColors.purple,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 7),
      child: Row(
        children: [
          Text(label, style: context.caption.copyWith(fontSize: 11)),
          const Spacer(),
          Flexible(
            child: Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.right,
              style: context.caption.copyWith(
                fontSize: 11,
                color: Colors.white70,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
