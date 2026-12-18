// Module-local Persian labels shared by the catalog read surfaces.
//
// These follow the module's existing hardcoded-Persian convention for
// read-only contextual labels (attribute event kinds, movement types, and the
// engine's D-159/D-161 warning strings are likewise inlined). They are
// candidates for the next lib/l10n/app_fa.arb sync; the arb and the committed
// generated localizations are intentionally left untouched by this change so
// the two can never drift apart.
library;

/// D-161: short badge shown in the product list and details when a manual
/// price needs review after a reference-price change.
const String kPriceReviewBadge = 'نیازمند بازبینی قیمت';

/// D-161: the reason line rendered under the affected price level — it names
/// the cause so the old price is never presented as up to date.
const String kPriceReviewReason =
    'قیمت دستی پس از تغییر قیمت مرجع نیازمند بازبینی است';

/// D-162: field-level rejection for a typed zero/negative sale price.
const String kPricePositiveRequired =
    'قیمت فروش باید بزرگ‌تر از صفر باشد (D-162)';
