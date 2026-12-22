package `in`.alien501.memizer

import androidx.core.content.FileProvider

/**
 * Lends single media files to other apps as `content://` URIs.
 *
 * A subclass, rather than FileProvider itself, so its manifest entry cannot
 * collide with the providers that plugins declare.
 */
class MediaFileProvider : FileProvider()
