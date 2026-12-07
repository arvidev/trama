import 'package:flutter/widgets.dart';

/// On the web there are no files of the device: the path is read as the
/// URL of the image.
ImageProvider fileImageProvider(String path, double scale) =>
    NetworkImage(path, scale: scale);
