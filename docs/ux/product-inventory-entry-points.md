# UX: Product inventory entry points

**Status:** Entry-point decision approved; interaction specification completed.  
**Platform:** Android-first, mobile-first, Persian RTL.  
**Scope:** Inventory operations launched from product details and warehouse details. This document defines navigation context and handoff behavior; receipt and inter-warehouse transfer domain lifecycles are approved; detailed screen composition remains to be designed in inventory-receipt-and-warehouse-transfer.md.

## 1. Approved decision

Inventory operations must be accessible from **both**:
1. The product's Inventory section (product-level entry point).
2. The relevant warehouse detail screen (warehouse-level entry point).

Both entry points must launch the same underlying document-based workflows. They must not create separate business rules or duplicate operation implementations.

## 2. Product-level entry point

From Product details > Inventory, provide access to:
- Receive stock
- Transfer stock
- Stocktake
- Stock movements

Context passed to the workflow:
- Product identity is preselected.
- If the product has variants, the user must select the relevant variant when the operation requires a specific sellable variant.
- For receipt, the user selects the destination warehouse.
- For transfer, the user selects source and destination warehouses.
- For stocktake, the user selects the warehouse to count.
- Stock movements opens the product's movement history, initially covering all warehouses; warehouse filters may be applied.

The product-level screen must not directly change quantities. All stock-changing operations continue through their appropriate documents.

## 3. Warehouse-level entry point

From a warehouse detail screen, provide context-aware access to the same operations:
- Receive stock: the current warehouse is preselected as destination.
- Transfer out: the current warehouse is preselected as source.
- Transfer in: the current warehouse is preselected as destination.
- Stocktake: the current warehouse is preselected for counting.
- Stock movements: open movement history filtered to the current warehouse.

The user may change a preselected warehouse only where the workflow and permissions allow it. Any change must be explicit and visible before document confirmation.

## 4. Transfer direction and context

Avoid an ambiguous single “Transfer” action when launched from a warehouse:
- “Transfer to another warehouse” sets the current warehouse as source.
- “Receive from another warehouse” sets the current warehouse as destination.

When launched from product details, neither warehouse is implied; the user selects both source and destination.

Source and destination must be different warehouses. The workflow must validate current available stock at the source and must not allow negative stock in Stage 1.

## 5. Shared workflow and navigation behavior

- Both entry points open the same canonical document workflow for the selected operation.
- The origin context (product, warehouse, selected tab, and relevant filter/scroll state) is retained for return navigation.
- After successful document finalization, return to the originating context and refresh affected inventory data.
- Do not optimistically present a stock change as finalized before the document succeeds.
- If the workflow is cancelled, return to the origin without changing stock.
- If saving/finalization fails, preserve entered data in the workflow where possible and show an actionable error.
- Draft documents must be clearly distinguished from finalized documents.
- The UI must not offer direct quantity editing as a shortcut.

## 6. Validation and unavailable states

- Insufficient available source stock: prevent transfer finalization and explain the shortage.
- Same source and destination: prevent continuation.
- Inactive, unavailable, or unauthorized warehouse: prevent its selection and explain why.
- Product with variants: require a variant selection where the operation is variant-specific; do not silently aggregate variant quantities into a specific variant operation.
- Missing required warehouse context: ask the user to select it before entering the document details.
- No permission for an operation: hide or disable the entry point with a clear explanation, while preserving permitted read-only access.
- Offline: use the app's local-first workflow and local data; clearly communicate any operation that cannot be completed under current offline constraints. Do not claim a document was finalized unless local persistence/finalization actually succeeded.

## 7. Warehouse inventory summary and detail navigation

Within Product details > Inventory:
- Show product quantity independently by warehouse.
- Show exact storage locations when configured.
- Show general/unallocated warehouse quantity when no exact location is assigned.
- Tapping a warehouse row opens that warehouse's context for the selected product.
- Preserve the selected product when opening warehouse context.
- Distinguish zero quantity from missing/unavailable data.
- If variants are enabled, make the aggregate total clearly identifiable and provide variant-level breakdown without implying that aggregate quantity is editable.

## 8. Stock movement history

- Product-level movement history starts unfiltered across warehouses.
- Warehouse-level movement history is filtered to that warehouse.
- Each movement should show movement type, date, quantity, warehouse, and source document where available.
- Opening a source document navigates to its read-only detail view, subject to permissions.
- Corrections must use the appropriate document-based correction flow; movement rows are not edited directly.

## 9. Acceptance criteria

- The same operation launched from either entry point follows the same business workflow and validations.
- Product context is retained when launched from Product details.
- Warehouse context is preselected correctly when launched from Warehouse details.
- Transfer direction is unambiguous in warehouse context.
- The user can return to the exact originating context after cancel or successful completion.
- Inventory is refreshed only after successful document persistence/finalization.
- No entry point permits direct stock mutation.
- Stage 1 negative-stock prohibition is enforced.
- Variant-specific operations cannot be applied to an unspecified variant.
- Empty, loading, offline, permission, and failure states are distinguishable.

## 10. Out of scope

- Detailed stocktake, issue, return, and adjustment forms. Receipt and inter-warehouse transfer form compositions/behavior are owner-approved in `inventory-receipt-and-warehouse-transfer.md` and UX-06 Package §§18.9–18.10; their detailed domain/ledger clarifications remain in that owning document.
- Full warehouse-management navigation and warehouse list UX.
- Costing/accounting calculations and document numbering rules.
- Visual detail beyond the bounded §11 addendum; shared tokens are governed by D-146.
- Implementation code.


## ۱۱. اعمال بصری ورودی‌های عملیات موجودی — Draft برای بازبینی مالک

این بخش فقط ظاهر نقاط ورود مصوب را مشخص می‌کند؛ هیچ عملیات موجودی مستقیمی اضافه نمی‌شود و همه مسیرها همچنان به گردش سندی مرجع می‌رسند.

- در جزئیات کالا > موجودی، چهار اقدام مصوب در شبکه دو ستونه با آیکون خطی، عنوان کوتاه فارسی و هدف لمسی حداقل 48×48dp نمایش داده شوند: «ورود موجودی»، «انتقال»، «شمارش موجودی» و «گردش‌ها».
- در جزئیات انبار، اقدامات با زمینه انبار جاری نمایش داده شوند. «انتقال به انبار دیگر» و «دریافت از انبار دیگر» دو عنوان/آیکون متمایز داشته باشند تا جهت انتقال مبهم نشود.
- اقدام فعال از Primary یا سطح PrimaryContainer استفاده کند؛ اقدام‌های ثانویه از Surface و Border. وضعیت غیرفعال باید دلیل متنی داشته باشد و فقط با کاهش opacity نشان داده نشود.
- اگر عملیات به انتخاب تنوع یا انبار نیاز دارد، نشانگر کوتاه «نیازمند انتخاب» کنار اقدام/در مرحله بعد نمایش داده شود؛ انتخاب خودکار پنهان انجام نشود.
- آیکون ورود موجودی با افزودن کالا به فاکتور اشتباه نشود؛ از نماد سبد خرید برای «افزودن به فاکتور» استفاده نشود.
- پس از انتخاب، عنوان صفحه مقصد باید زمینه محصول/انبار و جهت انتقال را آشکار کند. لغو یا موفقیت به همان زمینه مبدأ بازمی‌گردد.
- حالت بدون مجوز، نبود انبار فعال، موجودی ناموجود/قدیمی و خطای بارگذاری باید از صفر موجودی واقعی متمایز باشند.
- این مشخصات رنگ، فاصله و اجزای مشترک را از D-146 می‌گیرند؛ اندازه‌ها و وضعیت‌ها در 320/360/400dp و Light/Dark/System باید در QA دستگاه بررسی شوند. وضعیت این پیش‌نویس Draft است.
