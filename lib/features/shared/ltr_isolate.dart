// Mixed-script isolation (persian-ui.md: numbers inside RTL text must not
// be reordered; isolate numbers, codes and barcodes as LTR where needed).
//
// Uses explicit Unicode bidirectional isolates (LRI/PDI) so Latin codes,
// versions and phone-like values keep their visual order inside Persian
// RTL text. Pure Dart.
library;

const int _lri = 0x2066; // LEFT-TO-RIGHT ISOLATE
const int _pdi = 0x2069; // POP DIRECTIONAL ISOLATE

/// Wraps [value] in an LTR isolate so embedded Latin/digit runs keep their
/// order inside RTL text without affecting the surrounding direction.
String ltrIsolate(String value) =>
    String.fromCharCode(_lri) + value + String.fromCharCode(_pdi);
