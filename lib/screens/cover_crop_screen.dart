// SPDX-License-Identifier: GPL-3.0-only

import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

class CoverCropScreen extends StatefulWidget {
  const CoverCropScreen({super.key, required this.image, required this.banner});

  final File image;
  final bool banner;

  @override
  State<CoverCropScreen> createState() => _CoverCropScreenState();
}

class _CoverCropScreenState extends State<CoverCropScreen> {
  final GlobalKey _cropKey = GlobalKey();
  bool _saving = false;

  Future<void> _confirm() async {
    setState(() => _saving = true);
    try {
      final RenderRepaintBoundary boundary =
          _cropKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final ui.Image image = await boundary.toImage(pixelRatio: 2.5);
      final ByteData? data = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      image.dispose();
      if (!mounted || data == null) return;
      Navigator.of(
        context,
      ).pop(data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes));
    } catch (error) {
      if (mounted) {
        setState(() => _saving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not crop this image: $error')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final double aspect = widget.banner ? 16 / 9 : 2 / 3;
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.banner ? 'Crop banner' : 'Crop cover'),
        actions: <Widget>[
          TextButton(
            onPressed: _saving ? null : _confirm,
            child: _saving
                ? const SizedBox.square(
                    dimension: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Text('Save crop'),
          ),
        ],
      ),
      body: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final double width = constraints.maxWidth;
          final double height = (width / aspect).clamp(
            120.0,
            constraints.maxHeight - 40,
          );
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                RepaintBoundary(
                  key: _cropKey,
                  child: ClipRect(
                    child: SizedBox(
                      width: width,
                      height: height,
                      child: InteractiveViewer(
                        constrained: false,
                        minScale: 1,
                        maxScale: 5,
                        alignment: Alignment.center,
                        child: SizedBox(
                          width: width * 2,
                          height: height * 2,
                          child: Image.file(widget.image, fit: BoxFit.cover),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Pinch to zoom and drag to position',
                  style: TextStyle(color: Colors.white70),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
