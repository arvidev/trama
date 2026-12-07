import 'dart:io';

import 'package:flutter/widgets.dart';

/// The image of the file at [path] of the device, as `Image.file` reads
/// it.
ImageProvider fileImageProvider(String path, double scale) =>
    FileImage(File(path), scale: scale);
