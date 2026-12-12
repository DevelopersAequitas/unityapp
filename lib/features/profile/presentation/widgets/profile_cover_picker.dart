import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/services/default_covers.dart';
import '../../../../core/utils/app_image_picker_helper.dart';

enum _CoverChoice { gallery, camera, defaults }

Future<File?> pickProfileCover(BuildContext context) async {
  final choice = await showModalBottomSheet<_CoverChoice>(
    context: context,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Center(
            child: Text(
              'Choose a cover',
              style: Theme.of(sheet).textTheme.titleLarge,
            ),
          ),
          const SizedBox(height: 8),
          ListTile(
            leading: const Icon(Icons.photo_library_outlined),
            title: const Text('Choose from gallery'),
            subtitle: const Text('Pick an existing photo'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pop(sheet, _CoverChoice.gallery),
          ),
          const Divider(height: 1, indent: 56),
          ListTile(
            leading: const Icon(Icons.camera_alt_outlined),
            title: const Text('Take photo'),
            subtitle: const Text('Capture a new photo with camera'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pop(sheet, _CoverChoice.camera),
          ),
          const Divider(height: 1, indent: 56),
          ListTile(
            leading: const Icon(Icons.collections_outlined),
            title: const Text('Browse default covers'),
            subtitle: const Text('Choose from the Peers Global collection'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.pop(sheet, _CoverChoice.defaults),
          ),
        ],
      ),
    ),
  );
  if (choice == null || !context.mounted) return null;
  if (choice == _CoverChoice.defaults) {
    return Navigator.of(
      context,
    ).push<File>(MaterialPageRoute(builder: (_) => const _CoverGallery()));
  }
  final source = choice == _CoverChoice.gallery
      ? ImageSource.gallery
      : ImageSource.camera;
  final picked = await AppImagePickerHelper.pickCoverPhoto(
    context,
    source: source,
  );
  return picked == null ? null : File(picked.path);
}

class _CoverGallery extends StatefulWidget {
  const _CoverGallery();
  @override
  State<_CoverGallery> createState() => _CoverGalleryState();
}

class _CoverGalleryState extends State<_CoverGallery> {
  late Future<CoverCatalog> _catalog = _load();
  Future<CoverCatalog> _load() =>
      DefaultCovers.load(CoverCategory.profile, refresh: true);

  void _reload() {
    setState(() {
      _catalog = _load();
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Default covers')),
    body: SafeArea(
      child: FutureBuilder<CoverCatalog>(
        future: _catalog,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final catalog = snapshot.data;
          if (catalog == null || catalog.covers.isEmpty) {
            return ListTile(
              title: Text(
                catalog == null
                    ? 'Could not load Peers Global covers.'
                    : 'No Peers Global covers available yet.',
              ),
              trailing: TextButton(
                onPressed: _reload,
                child: const Text('Retry'),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
            itemCount: catalog.covers.length,
            itemBuilder: (context, index) {
              final cover = catalog.covers[index];
              return _CoverTile(
                key: ValueKey((_catalog, cover.id, cover.url)),
                cover: cover,
                reload: _reload,
              );
            },
          );
        },
      ),
    ),
  );
}

class _CoverTile extends StatefulWidget {
  final CoverOption cover;
  final VoidCallback reload;
  const _CoverTile({super.key, required this.cover, required this.reload});
  @override
  State<_CoverTile> createState() => _CoverTileState();
}

class _CoverTileState extends State<_CoverTile> {
  late final Future<File?> _image = _download();
  bool _retrying = false;

  Future<File?> _download() async {
    try {
      return await DefaultCacheManager()
          .getSingleFile(widget.cover.url)
          .timeout(const Duration(seconds: 25));
    } on Exception {
      // A published catalog entry may point to a missing storage object.
      return null;
    }
  }

  Future<void> _retryImage() async {
    if (_retrying) return;
    _retrying = true;
    try {
      await DefaultCacheManager().removeFile(widget.cover.url);
    } on Exception {
      // A failed request may never have created a cache entry.
    }
    if (!mounted) return;
    // Reload the catalog too, in case the admin replaced the image URL.
    widget.reload();
  }

  Widget _retry() => Center(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text('Cover unavailable'),
        TextButton.icon(
          icon: const Icon(Icons.refresh),
          label: const Text('Retry'),
          onPressed: _retryImage,
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final title = widget.cover.title.isEmpty
        ? 'Peers Global'
        : widget.cover.title;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: AspectRatio(
          aspectRatio: 3,
          child: ColoredBox(
            color: theme.colorScheme.surfaceContainerHighest,
            child: FutureBuilder<File?>(
              future: _image,
              builder: (context, snapshot) {
                const loading = Center(child: CircularProgressIndicator());
                if (snapshot.connectionState != ConnectionState.done) {
                  return loading;
                }
                final file = snapshot.data;
                if (file == null) return _retry();
                // Only offer the decoded file shown in the preview. Catalog IDs
                // are not upload IDs, so use the existing profile upload flow.
                return Image.file(
                  file,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => _retry(),
                  frameBuilder: (context, child, frame, _) => frame == null
                      ? loading
                      : Semantics(
                          button: true,
                          label: 'Use $title',
                          child: GestureDetector(
                            onTap: () => Navigator.pop(context, file),
                            child: child,
                          ),
                        ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
